enum MealType { breakfast, lunch, dinner, snacks }

class DailyNutrition {
  final int calorieGoal;
  final double proteinGoal;
  final double fatGoal;
  final double carbGoal;
  
  final int totalCalories;
  final double totalProtein;
  final double totalFat;
  final double totalCarbs;

  DailyNutrition({
    this.calorieGoal = 2900,
    this.proteinGoal = 125,
    this.fatGoal = 80,
    this.carbGoal = 300,
    this.totalCalories = 0,
    this.totalProtein = 0.0,
    this.totalFat = 0.0,
    this.totalCarbs = 0.0,
  });

  double get calorieProgress => (totalCalories / calorieGoal).clamp(0.0, 1.0);
  double get proteinProgress => (totalProtein / proteinGoal).clamp(0.0, 1.0);
  double get fatProgress => (totalFat / fatGoal).clamp(0.0, 1.0);
  double get carbProgress => (totalCarbs / carbGoal).clamp(0.0, 1.0);
}
