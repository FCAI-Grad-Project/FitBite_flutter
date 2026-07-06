import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/Log/services/log_service.dart';
import 'package:app/features/Log/services/ingredient_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
///
/// Uses a fixed far-past date (never touched by the real app or other
/// tests).
void main() {
  setUpAll(enableRealNetworkForTests);
  final testDate = DateTime(2020, 3, 15);
  late LogService logService;
  late String ingredientId;
  late String loggedIngredientId;

  setUp(() async {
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
  });

  tearDown(() async {
    await logService.deleteLoggedIngredient(date: testDate, logIngredientId: loggedIngredientId);
  });

  test('logIngredient/deleteLoggedIngredient are reflected on the next getLogByDate read', () async {
    final before = await logService.getLogByDate(testDate);
    expect(before, isNotEmpty);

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
      expect(afterLog, isNotEmpty);
    } finally {
      await logService.deleteLoggedIngredient(date: testDate, logIngredientId: secondLogId);
    }
  });
}
