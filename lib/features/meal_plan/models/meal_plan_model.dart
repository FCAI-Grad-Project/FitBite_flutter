class MealPlan {
  final String id;
  final String description;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime createdAt;
  final int? mealCount;

  MealPlan({
    required this.id,
    required this.description,
    required this.startDate,
    required this.endDate,
    required this.createdAt,
    this.mealCount,
  });

  factory MealPlan.fromJson(Map<String, dynamic> json) {
    return MealPlan(
      id: json['id'] ?? '',
      description: json['description'] ?? '',
      startDate: DateTime.parse(json['start_date'] as String),
      endDate: DateTime.parse(json['end_date'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
      mealCount: json['meal_count'] as int?,
    );
  }
}

class SuggestedMeal {
  final String id;
  final String name;
  final String type;
  final double proteinGrams;
  final double carbGrams;
  final double fatGrams;
  final double servingSize;
  final String servingUnit;
  final int estimatedTimeMin;
  final int calories;

  SuggestedMeal({
    required this.id,
    required this.name,
    required this.type,
    required this.proteinGrams,
    required this.carbGrams,
    required this.fatGrams,
    required this.servingSize,
    required this.servingUnit,
    required this.estimatedTimeMin,
    required this.calories,
  });

  factory SuggestedMeal.fromJson(Map<String, dynamic> json) {
    return SuggestedMeal(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      type: json['type'] ?? '',
      proteinGrams: (json['protein_grams'] ?? 0).toDouble(),
      carbGrams: (json['carb_grams'] ?? 0).toDouble(),
      fatGrams: (json['fat_grams'] ?? 0).toDouble(),
      servingSize: (json['serving_size'] ?? 0).toDouble(),
      servingUnit: json['serving_unit'] ?? 'g',
      estimatedTimeMin: (json['estimated_time_to_prepare_min'] ?? 0).toInt(),
      calories: (json['calories'] ?? 0).toInt(),
    );
  }
}

class MealPlanEntry {
  final String id;
  final String mealId;
  final String plannedDate;
  final String mealType;

  MealPlanEntry({
    required this.id,
    required this.mealId,
    required this.plannedDate,
    required this.mealType,
  });

  factory MealPlanEntry.fromJson(Map<String, dynamic> json) {
    return MealPlanEntry(
      id: json['id'] ?? '',
      mealId: json['meal_id'] ?? '',
      plannedDate: json['planned_date'] ?? '',
      mealType: json['meal_type'] ?? '',
    );
  }
}

// Map<date, Map<mealType, List<SuggestedMeal>>>
typedef MealPlanSuggestions = Map<String, Map<String, List<SuggestedMeal>>>;

MealPlanSuggestions parseSuggestions(Map<String, dynamic> data) {
  return data.map((date, dayData) {
    final dayMap = (dayData as Map<String, dynamic>).map((mealType, meals) {
      final list = (meals as List<dynamic>)
          .map((m) => SuggestedMeal.fromJson(m as Map<String, dynamic>))
          .toList();
      return MapEntry(mealType, list);
    });
    return MapEntry(date, dayMap);
  });
}
