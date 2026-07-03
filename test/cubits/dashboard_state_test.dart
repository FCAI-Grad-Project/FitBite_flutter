import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/nutration/cubits/dashboard_state.dart';
import 'package:app/features/nutration/models/nutrition_model.dart';
import 'package:app/features/Log/models/food_item.dart';

FoodItem _item({required double kcal100, required double qty}) => FoodItem(
      id: 'i1',
      name: 'Test food',
      kcalPer100: kcal100,
      carbsPer100: 0,
      proteinPer100: 0,
      fatPer100: 0,
      unit: 'g',
      quantity: qty,
    );

LoggedMeal _meal({
  double baseCalories = 0,
  double baseProtein = 0,
  double baseCarbs = 0,
  double baseFat = 0,
  double portionMultiplier = 1,
}) =>
    LoggedMeal(
      logId: 'l1',
      mealId: 'm1',
      name: 'Test meal',
      baseCalories: baseCalories,
      baseProtein: baseProtein,
      baseCarbs: baseCarbs,
      baseFat: baseFat,
      mealType: 'BREAKFAST',
      portionMultiplier: portionMultiplier,
    );

void main() {
  group('LoggedMeal.kcal', () {
    test('derives calories from macros when they are present', () {
      final meal = _meal(baseProtein: 10, baseCarbs: 20, baseFat: 5, portionMultiplier: 1);
      // 10*4 + 20*4 + 5*9 = 40 + 80 + 45 = 165
      expect(meal.kcal, 165);
    });

    test('scales by portionMultiplier', () {
      final meal = _meal(baseProtein: 10, baseCarbs: 20, baseFat: 5, portionMultiplier: 2);
      expect(meal.kcal, 330);
    });

    test('falls back to baseCalories when macros are all zero', () {
      final meal = _meal(baseCalories: 250, portionMultiplier: 1);
      expect(meal.kcal, 250);
    });
  });

  group('DashboardState derived totals', () {
    test('totalCal sums both loose ingredients and logged meals', () {
      final mealItems = {
        MealType.breakfast: [_item(kcal100: 200, qty: 100)], // 200 kcal
        MealType.lunch: <FoodItem>[],
        MealType.dinner: <FoodItem>[],
        MealType.snacks: <FoodItem>[],
      };
      final mealLogs = {
        MealType.breakfast: <LoggedMeal>[],
        MealType.lunch: [_meal(baseCalories: 300)], // 300 kcal
        MealType.dinner: <LoggedMeal>[],
        MealType.snacks: <LoggedMeal>[],
      };
      final state = DashboardState(
        date: DateTime(2026, 1, 1),
        mealItems: mealItems,
        mealLogs: mealLogs,
      );

      expect(state.totalCal, 500);
    });

    test('totalProtein/totalCarb/totalFat only come from loose ingredients, scaled by quantity', () {
      final item = FoodItem(
        id: 'i1',
        name: 'Chicken',
        kcalPer100: 0,
        carbsPer100: 10,
        proteinPer100: 20,
        fatPer100: 5,
        unit: 'g',
        quantity: 150, // 1.5x the per-100g values
      );
      final state = DashboardState(
        date: DateTime(2026, 1, 1),
        mealItems: {
          MealType.breakfast: [item],
          MealType.lunch: <FoodItem>[],
          MealType.dinner: <FoodItem>[],
          MealType.snacks: <FoodItem>[],
        },
      );

      expect(state.totalProtein, 30); // 20 * 1.5
      expect(state.totalCarb, 15); // 10 * 1.5
      expect(state.totalFat, 7.5); // 5 * 1.5
    });

    test('empty state has zero totals', () {
      final state = DashboardState(date: DateTime(2026, 1, 1));
      expect(state.totalCal, 0);
      expect(state.totalProtein, 0);
      expect(state.totalCarb, 0);
      expect(state.totalFat, 0);
    });
  });

  group('DashboardState.copyWith', () {
    test('unspecified fields keep their previous value', () {
      final original = DashboardState(date: DateTime(2026, 1, 1), waterMl: 250, calGoal: 2000);
      final copy = original.copyWith(waterMl: 500);

      expect(copy.waterMl, 500);
      expect(copy.calGoal, 2000, reason: 'calGoal was not passed, should be preserved');
      expect(copy.date, original.date);
    });

    test('syncErrorMessage persists across unrelated copyWith calls until explicitly cleared', () {
      final withError = DashboardState(date: DateTime(2026, 1, 1))
          .copyWith(syncErrorMessage: 'failed to save X');
      final afterUnrelatedUpdate = withError.copyWith(waterMl: 100);

      expect(afterUnrelatedUpdate.syncErrorMessage, 'failed to save X',
          reason: 'an unrelated copyWith must not silently drop the pending error');

      final cleared = afterUnrelatedUpdate.copyWith(clearSyncError: true);
      expect(cleared.syncErrorMessage, isNull);
    });

    test('goalType/targetWeightKg default to unspecified (null) when omitted, not overwritten with 0', () {
      final state = DashboardState(date: DateTime(2026, 1, 1), targetWeightKg: 80, goalType: 'LOSE_WEIGHT');
      final copy = state.copyWith(waterMl: 10); // unrelated field
      expect(copy.targetWeightKg, 80);
      expect(copy.goalType, 'LOSE_WEIGHT');
    });
  });
}
