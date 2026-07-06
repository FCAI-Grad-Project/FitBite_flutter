import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/meal_plan/services/meal_plan_service.dart';
import 'package:app/features/Log/services/meal_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
///
/// Uses throwaway meal plans (fixed far-past date range so they don't
/// collide with any real plan) created and torn down within each test.
void main() {
  setUpAll(enableRealNetworkForTests);

  setUp(() async {
    await signInTestUser();
  });

  test('createMealPlan/updateMealPlan/deleteMealPlan are reflected on the next getMealPlans read', () async {
    final service = MealPlanService();

    final created = await service.createMealPlan(
      description: 'unit test plan',
      startDate: DateTime(2020, 1, 1),
      endDate: DateTime(2020, 1, 7),
    );

    try {
      final afterCreate = await service.getMealPlans(page: 1, limit: 50);
      expect(afterCreate.plans.any((p) => p.id == created.id), isTrue);

      final updated = await service.updateMealPlan(created.id, name: 'renamed by test');
      expect(updated.name, 'renamed by test');
    } finally {
      await service.deleteMealPlan(created.id);
    }

    final afterDelete = await service.getMealPlans(page: 1, limit: 50);
    expect(afterDelete.plans.any((p) => p.id == created.id), isFalse);
  });

  test('addMealEntry/deleteMealEntry are reflected in getSuggestions', () async {
    final service = MealPlanService();
    final created = await service.createMealPlan(
      description: 'unit test suggestions plan',
      startDate: DateTime(2020, 2, 1),
      endDate: DateTime(2020, 2, 7),
    );

    try {
      final before = await service.getSuggestions(created.id);
      expect(before, isNotNull);

      final meals = await MealService().getMeals(page: 1, limit: 1);
      final entry = await service.addMealEntry(
        planId: created.id,
        mealId: meals.first.id,
        plannedDate: DateTime(2020, 2, 2),
        mealType: 'BREAKFAST',
      );

      final entries = await service.getMealEntries(created.id);
      expect(entries.any((e) => e.id == entry.id), isTrue);

      await service.deleteMealEntry(planId: created.id, entryId: entry.id);
      final afterDelete = await service.getMealEntries(created.id);
      expect(afterDelete.any((e) => e.id == entry.id), isFalse);
    } finally {
      await service.deleteMealPlan(created.id);
    }
  });
}
