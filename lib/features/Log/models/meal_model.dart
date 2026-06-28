import 'package:flutter/foundation.dart';

class MealTag {
  final String id;
  final String name;
  final String description;

  MealTag({required this.id, required this.name, required this.description});

  factory MealTag.fromJson(Map<String, dynamic> json) {
    final tag = json['tag'] as Map<String, dynamic>? ?? json;
    return MealTag(
      id: tag['id'] ?? '',
      name: tag['name'] ?? '',
      description: tag['description'] ?? '',
    );
  }
}

class MealIngredient {
  final String ingredientId;
  final String name;
  final double quantity;
  final String unit;
  final double caloriesContribution;
  final double proteinContribution;
  final double carbContribution;
  final double fatContribution;

  MealIngredient({
    required this.ingredientId,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.caloriesContribution,
    required this.proteinContribution,
    required this.carbContribution,
    required this.fatContribution,
  });

  factory MealIngredient.fromJson(Map<String, dynamic> json) {
    final ingredient = json['ingredient'] as Map<String, dynamic>? ?? {};
    return MealIngredient(
      ingredientId: json['ingredient_id'] ?? ingredient['id'] ?? '',
      name: ingredient['name'] ?? '',
      quantity: (json['quantity'] ?? 0).toDouble(),
      unit: json['unit'] ?? 'g',
      caloriesContribution: (json['calories_contribution'] ?? 0).toDouble(),
      proteinContribution: (json['protein_contribution'] ?? 0).toDouble(),
      carbContribution: (json['carb_contribution'] ?? 0).toDouble(),
      fatContribution: (json['fat_contribution'] ?? 0).toDouble(),
    );
  }
}

class Meal {
  final String id;
  final String name;
  final String description;
  final String type;
  final double proteinGrams;
  final double carbGrams;
  final double fatGrams;
  final double servingSize;
  final String servingUnit;
  final int estimatedTimeMin;
  final String recipeInstructions;
  final bool isPublic;
  final bool isApproved;
  final String? photoUrl;
  final List<MealTag> tags;
  final List<MealIngredient> ingredients;

  Meal({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.proteinGrams,
    required this.carbGrams,
    required this.fatGrams,
    required this.servingSize,
    required this.servingUnit,
    required this.estimatedTimeMin,
    required this.recipeInstructions,
    required this.isPublic,
    required this.isApproved,
    this.photoUrl,
    required this.tags,
    required this.ingredients,
  });

  double get totalCalories => (proteinGrams * 4) + (carbGrams * 4) + (fatGrams * 9);

  factory Meal.fromJson(Map<String, dynamic> json) {
    // Temporary: log all keys to identify the photo URL field name
    debugPrint('[Meal.fromJson] keys: ${json.keys.toList()} | photo_url=${json['photo_url']} | image_url=${json['image_url']}');

    final tagsList = (json['tags'] as List<dynamic>? ?? [])
        .map((t) => MealTag.fromJson(t as Map<String, dynamic>))
        .toList();

    final ingredientsList = (json['ingredients'] as List<dynamic>? ?? [])
        .map((i) => MealIngredient.fromJson(i as Map<String, dynamic>))
        .toList();

    return Meal(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      type: json['type'] ?? '',
      proteinGrams: (json['protein_grams'] ?? 0).toDouble(),
      carbGrams: (json['carb_grams'] ?? 0).toDouble(),
      fatGrams: (json['fat_grams'] ?? 0).toDouble(),
      servingSize: (json['serving_size'] ?? 0).toDouble(),
      servingUnit: json['serving_unit'] ?? 'g',
      estimatedTimeMin: (json['estimated_time_to_prepare_min'] ?? 0).toInt(),
      recipeInstructions: json['recipe_instructions'] ?? '',
      isPublic: json['is_public'] ?? false,
      isApproved: json['is_approved'] ?? false,
      photoUrl: json['photo_url'] as String? ?? json['image_url'] as String?,
      tags: tagsList,
      ingredients: ingredientsList,
    );
  }
}
