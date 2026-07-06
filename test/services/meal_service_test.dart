import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/Log/services/meal_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
void main() {
  setUpAll(enableRealNetworkForTests);

  setUp(() async {
    await signInTestUser();
  });

  test('createMeal/updateMeal/deleteMeal are reflected on the next getMealById read', () async {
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
      final firstRead = await service.getMealById(created.id);
      expect(firstRead.id, created.id);

      final updated = await service.updateMeal(created.id, {'name': '${created.name} (edited)'});
      final afterUpdate = await service.getMealById(created.id);
      expect(afterUpdate.name, updated.name);
      expect(afterUpdate.name, contains('(edited)'));
    } finally {
      await service.deleteMeal(created.id);
    }

    // After delete, a subsequent fetch has to go back to the network and
    // fail, since the meal no longer exists.
    expect(
      () => service.getMealById(created.id),
      throwsA(anything),
      reason: 'deleted meal should no longer resolve',
    );
  });
}
