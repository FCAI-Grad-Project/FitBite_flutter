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
    MealPlanService.clearCache();
    await signInTestUser();
  });

  test('getMealPlans caches per (page,limit) — same query returns the identical instance', () async {
    final service = MealPlanService();
    final first = await service.getMealPlans(page: 1, limit: 5);
    final second = await service.getMealPlans(page: 1, limit: 5);

    expect(identical(first, second), isTrue);
  });

  test('getMealPlans treats a different query as a cache miss', () async {
    final service = MealPlanService();
    final page1 = await service.getMealPlans(page: 1, limit: 5);
    final page2 = await service.getMealPlans(page: 2, limit: 5);

    expect(identical(page1, page2), isFalse);
  });

  test('createMealPlan/updateMealPlan/deleteMealPlan invalidate the plans cache', () async {
    final service = MealPlanService();
    final before = await service.getMealPlans(page: 1, limit: 5);

    final created = await service.createMealPlan(
      description: 'unit test plan',
      startDate: DateTime(2020, 1, 1),
      endDate: DateTime(2020, 1, 7),
    );

    try {
      final afterCreate = await service.getMealPlans(page: 1, limit: 5);
      expect(identical(before, afterCreate), isFalse,
          reason: 'creating a plan must invalidate the cached list');

      final updated = await service.updateMealPlan(created.id, name: 'renamed by test');
      expect(updated.name, 'renamed by test');
      final afterUpdate = await service.getMealPlans(page: 1, limit: 5);
      expect(identical(afterCreate, afterUpdate), isFalse,
          reason: 'updating a plan must invalidate the cached list too');
    } finally {
      await service.deleteMealPlan(created.id);
    }

    final afterDelete = await service.getMealPlans(page: 1, limit: 5);
    expect(identical(before, afterDelete), isFalse,
        reason: 'deleting must invalidate the cache too, not leave the old list cached');
  });

  test('getSuggestions caches per plan, and adding/removing an entry invalidates it', () async {
    final service = MealPlanService();
    final created = await service.createMealPlan(
      description: 'unit test suggestions plan',
      startDate: DateTime(2020, 2, 1),
      endDate: DateTime(2020, 2, 7),
    );

    try {
      final first = await service.getSuggestions(created.id);
      final second = await service.getSuggestions(created.id);
      expect(identical(first, second), isTrue);

      final meals = await MealService().getMeals(page: 1, limit: 1);
      final entry = await service.addMealEntry(
        planId: created.id,
        mealId: meals.first.id,
        plannedDate: DateTime(2020, 2, 2),
        mealType: 'BREAKFAST',
      );

      final afterAdd = await service.getSuggestions(created.id);
      expect(identical(first, afterAdd), isFalse,
          reason: 'adding an entry must invalidate that plan\'s cached suggestions');

      await service.deleteMealEntry(planId: created.id, entryId: entry.id);
      final afterDelete = await service.getSuggestions(created.id);
      expect(identical(afterAdd, afterDelete), isFalse,
          reason: 'deleting an entry must invalidate the cache too');
    } finally {
      await service.deleteMealPlan(created.id);
    }
  });
}
