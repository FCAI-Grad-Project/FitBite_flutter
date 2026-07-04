import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/Log/services/ingredient_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
void main() {
  setUpAll(enableRealNetworkForTests);

  setUp(() async {
    IngredientService.clearCache();
    await signInTestUser();
  });

  test('getIngredients caches per query — same query returns the identical list instance', () async {
    final service = IngredientService();
    final first = await service.getIngredients(page: 1, limit: 5);
    final second = await service.getIngredients(page: 1, limit: 5);

    expect(first, isNotEmpty);
    expect(identical(first, second), isTrue);
  });

  test('getIngredients treats a different query as a cache miss', () async {
    final service = IngredientService();
    final page1 = await service.getIngredients(page: 1, limit: 5);
    final page2 = await service.getIngredients(page: 2, limit: 5);

    expect(identical(page1, page2), isFalse);
  });

  test('getIngredientById caches permanently — ingredients are never user-edited', () async {
    final service = IngredientService();
    final list = await service.getIngredients(page: 1, limit: 1);
    final id = list.first.id;

    final first = await service.getIngredientById(id);
    final second = await service.getIngredientById(id);

    expect(identical(first, second), isTrue);
  });

  test('clearCache forces a fresh fetch for both list and by-id caches', () async {
    final service = IngredientService();
    final list = await service.getIngredients(page: 1, limit: 1);
    final id = list.first.id;
    final firstById = await service.getIngredientById(id);

    IngredientService.clearCache();

    final secondList = await service.getIngredients(page: 1, limit: 1);
    final secondById = await service.getIngredientById(id);

    expect(identical(list, secondList), isFalse);
    expect(identical(firstById, secondById), isFalse);
  });
}
