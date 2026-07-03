import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/Log/services/log_service.dart';
import 'package:app/features/Log/services/ingredient_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
///
/// Uses a fixed far-past date (never touched by the real app or other
/// tests). A 404 (no log yet) isn't cached at all — only the found-log path
/// populates `_logByDateCache` — so each test logs one throwaway ingredient
/// first to guarantee a real, cacheable 200 response, and cleans it up.
void main() {
  setUpAll(enableRealNetworkForTests);
  final testDate = DateTime(2020, 3, 15);
  late LogService logService;
  late String ingredientId;
  late String loggedIngredientId;

  setUp(() async {
    LogService.clearCache();
    await signInTestUser();
    logService = LogService();

    final ingredients = await IngredientService().getIngredients(page: 1, limit: 1);
    ingredientId = ingredients.first.id;
    final result = await logService.logIngredient(
      date: testDate,
      ingredientId: ingredientId,
      quantity: 100,
      unit: 'g',
      mealType: 'BREAKFAST',
    );
    loggedIngredientId = result['id'] as String;
    LogService.clearCache();
  });

  tearDown(() async {
    await logService.deleteLoggedIngredient(date: testDate, logIngredientId: loggedIngredientId);
  });

  test('getLogByDate caches per date — same date returns the identical map instance', () async {
    final first = await logService.getLogByDate(testDate);
    final second = await logService.getLogByDate(testDate);

    expect(identical(first, second), isTrue);
  });

  test('a different date is a cache miss', () async {
    final day1 = await logService.getLogByDate(testDate);
    final day2 = await logService.getLogByDate(testDate.add(const Duration(days: 1)));

    expect(identical(day1, day2), isFalse);
  });

  test('logIngredient/deleteLoggedIngredient invalidate that date\'s cache', () async {
    final before = await logService.getLogByDate(testDate);

    final result = await logService.logIngredient(
      date: testDate,
      ingredientId: ingredientId,
      quantity: 50,
      unit: 'g',
      mealType: 'LUNCH',
    );
    final secondLogId = result['id'] as String;

    try {
      final afterLog = await logService.getLogByDate(testDate);
      expect(identical(before, afterLog), isFalse,
          reason: 'logging an ingredient must invalidate the cached day');
    } finally {
      await logService.deleteLoggedIngredient(date: testDate, logIngredientId: secondLogId);
    }

    final afterDelete = await logService.getLogByDate(testDate);
    expect(identical(before, afterDelete), isFalse,
        reason: 'deleting must invalidate the cache too, not leave a stale version cached');
  });
}
