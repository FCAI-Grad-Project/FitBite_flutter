import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/Log/services/meal_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
void main() {
  setUpAll(enableRealNetworkForTests);

  setUp(() async {
    MealService.clearCache();
    await signInTestUser();
  });

  test('getMeals caches per query — same query returns the identical list instance', () async {
    final service = MealService();
    final first = await service.getMeals(page: 1, limit: 5);
    final second = await service.getMeals(page: 1, limit: 5);

    expect(identical(first, second), isTrue);
  });

  test('getMeals treats a different query as a cache miss', () async {
    final service = MealService();
    final page1 = await service.getMeals(page: 1, limit: 5);
    final page2 = await service.getMeals(page: 2, limit: 5);

    expect(identical(page1, page2), isFalse);
  });

  test('getMealById caches, and create/update/delete correctly invalidate it', () async {
    final service = MealService();

    // Create a throwaway meal owned by the test account so we're free to
    // mutate/delete it without touching shared seed data.
    final created = await service.createMeal({
      'name': 'Unit test meal ${DateTime.now().millisecondsSinceEpoch}',
      'description': 'created by meal_service_test.dart',
      'type': 'SNACK',
      'protein_grams': 10.0,
      'carb_grams': 10.0,
      'fat_grams': 10.0,
      'serving_size': 100.0,
      'serving_unit': 'g',
      'estimated_time_to_prepare_min': 5,
      'recipe_instructions': 'n/a',
      'is_public': false,
      'ingredients': <Map<String, dynamic>>[],
      'tag_ids': <String>[],
    });

    try {
      // getMealById should return the exact instance createMeal already
      // cached, with no extra network round-trip.
      final firstRead = await service.getMealById(created.id);
      expect(identical(firstRead, created), isTrue);

      final updated = await service.updateMeal(created.id, {'name': '${created.name} (edited)'});
      final afterUpdate = await service.getMealById(created.id);
      expect(identical(afterUpdate, updated), isTrue);
      expect(afterUpdate.name, contains('(edited)'));
    } finally {
      await service.deleteMeal(created.id);
    }

    // After delete, the by-id cache entry must be gone — a subsequent
    // fetch has to go back to the network (and fail, since it's gone).
    expect(
      () => service.getMealById(created.id),
      throwsA(anything),
      reason: 'deleted meal should no longer resolve, proving the cache was not left stale',
    );
  });
}
