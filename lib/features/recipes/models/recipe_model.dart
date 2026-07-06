String _fmtQty(num q) =>
    q == q.roundToDouble() ? q.toInt().toString() : q.toString();

DateTime? _parseDate(dynamic v) =>
    v == null ? null : DateTime.tryParse(v as String);

// ─── Top level response (paginated) ───────────────────────────────────────────

class MealsResponse {
  final bool success;
  final int statusCode;
  final MealsData data;
  final String timestamp;

  const MealsResponse({
    required this.success,
    required this.statusCode,
    required this.data,
    required this.timestamp,
  });

  factory MealsResponse.fromJson(Map<String, dynamic> json) => MealsResponse(
        success: json['success'] as bool? ?? false,
        statusCode: json['statusCode'] as int? ?? 0,
        data: MealsData.fromJson(json['data'] as Map<String, dynamic>? ?? {}),
        timestamp: json['timestamp'] as String? ?? '',
      );
}

class MealsData {
  final List<Meal> meals;
  final MetaInfo meta;

  const MealsData({required this.meals, required this.meta});

  factory MealsData.fromJson(Map<String, dynamic> json) => MealsData(
        meals: (json['meals'] as List<dynamic>? ?? [])
            .map((e) => Meal.fromJson(e as Map<String, dynamic>))
            .toList(),
        meta: MetaInfo.fromJson(json['meta'] as Map<String, dynamic>? ?? {}),
      );
}

class MetaInfo {
  final int total;
  final int page;
  final int limit;
  final int totalPages;
  final bool hasNext;
  final bool hasPrev;

  const MetaInfo({
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
    required this.hasNext,
    required this.hasPrev,
  });

  factory MetaInfo.fromJson(Map<String, dynamic> json) => MetaInfo(
        total: json['total'] as int? ?? 0,
        page: json['page'] as int? ?? 1,
        limit: json['limit'] as int? ?? 10,
        totalPages: json['total_pages'] as int? ?? 1,
        hasNext: json['has_next'] as bool? ?? false,
        hasPrev: json['has_prev'] as bool? ?? false,
      );
}

// ─── Simple response (featured / recommended — no pagination meta) ─────────────

class SimpleRecipesResponse {
  final bool success;
  final List<Meal> meals;

  const SimpleRecipesResponse({required this.success, required this.meals});

  factory SimpleRecipesResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? {};
    return SimpleRecipesResponse(
      success: json['success'] as bool? ?? false,
      meals: (data['meals'] as List<dynamic>? ?? [])
          .map((e) => Meal.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

// ─── Meal ─────────────────────────────────────────────────────────────────────

class Meal {
  final String id;
  final String name;
  final String? description;
  final String type;
  final int proteinGrams;
  final int carbGrams;
  final int fatGrams;
  final int servingSize;
  final String servingUnit;
  final int estimatedTimeToPrepareMin;
  final String? recipeInstructions;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<String> tags;
  final List<MealIngredient> ingredients;
  final MealVisibility? visibility;
  final int favoritesCount;
  final String? imageUrl;
  final int? _directCalories;

  const Meal({
    required this.id,
    required this.name,
    this.description,
    required this.type,
    required this.proteinGrams,
    required this.carbGrams,
    required this.fatGrams,
    required this.servingSize,
    required this.servingUnit,
    required this.estimatedTimeToPrepareMin,
    this.recipeInstructions,
    required this.createdBy,
    this.createdAt,
    this.updatedAt,
    this.tags = const [],
    this.ingredients = const [],
    this.visibility,
    this.favoritesCount = 0,
    this.imageUrl,
    int? directCalories,
  }) : _directCalories = directCalories;

  factory Meal.fromJson(Map<String, dynamic> json) => Meal(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        description: json['description'] as String?,
        type: json['type'] as String? ?? 'SNACK',
        proteinGrams: (json['protein_grams'] as num?)?.toInt() ?? 0,
        carbGrams: (json['carb_grams'] as num?)?.toInt() ?? 0,
        fatGrams: (json['fat_grams'] as num?)?.toInt() ?? 0,
        servingSize: (json['serving_size'] as num?)?.toInt() ?? 0,
        servingUnit: json['serving_unit'] as String? ?? '',
        estimatedTimeToPrepareMin:
            (json['estimated_time_to_prepare_min'] as num?)?.toInt() ?? 0,
        recipeInstructions: json['recipe_instructions'] as String?,
        createdBy: json['created_by'] as String? ?? '',
        createdAt: _parseDate(json['created_at']),
        updatedAt: _parseDate(json['updated_at']),
        tags: (json['tags'] as List<dynamic>? ?? []).map((e) {
          if (e is Map<String, dynamic>) {
            final tag = e['tag'] as Map<String, dynamic>?;
            return tag?['name'] as String? ?? e['name'] as String? ?? '';
          }
          return e.toString();
        }).where((s) => s.isNotEmpty).toList(),
        ingredients: (json['ingredients'] as List<dynamic>? ?? [])
            .map((e) => e as Map<String, dynamic>)
            .where((e) => e['ingredient'] != null || e['id'] != null)
            .map(MealIngredient.fromJson)
            .toList(),
        visibility: json['visibility'] == null
            ? null
            : MealVisibility.fromJson(
                json['visibility'] as Map<String, dynamic>),
        favoritesCount:
            ((json['_count'] as Map<String, dynamic>?)?['favorites'] as num?)
                ?.toInt() ??
                0,
        imageUrl: json['image_url'] as String? ?? json['image_key'] as String?,
        directCalories: (json['calories'] as num?)?.toInt(),
      );

  // ── Convenience getters ───────────────────────────────────────────────────

  String get title => name;

  int get prepTime => estimatedTimeToPrepareMin;

  int get calories =>
      _directCalories ??
      (proteinGrams * 4 + carbGrams * 4 + fatGrams * 9).round();

  int? get highlightKcal => calories;

  int get protein => proteinGrams;
  int get carbs => carbGrams;
  int get fat => fatGrams;

  String get imageUrlSafe => imageUrl ?? '';

  String get servingLabel =>
      servingSize > 0 ? '$servingSize$servingUnit' : '';

  String get difficulty => 'N/A';

  NutritionInfo get nutrition => NutritionInfo(
        calories: calories,
        carbs: carbGrams,
        protein: proteinGrams,
        fat: fatGrams,
        fiber: null,
      );

  List<IngredientGroup> get ingredientGroups => ingredients.isEmpty
      ? const []
      : [
          IngredientGroup(
            groupName: 'Ingredients',
            items: ingredients
                .map((i) =>
                    '${i.ingredient.name} (${_fmtQty(i.quantity)}${i.unit})')
                .toList(),
          ),
        ];

  List<String> get instructions {
    final raw = recipeInstructions?.trim();
    if (raw == null || raw.isEmpty) return const [];

    // Try newline split first (most common in DB)
    final byNewline = raw
        .split(RegExp(r'\r?\n'))
        .map((s) => s.replaceFirst(RegExp(r'^\d+[\.\)]\s*'), '').trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (byNewline.length > 1) return byNewline;

    // Fallback: split by ". " sentence boundaries
    return raw
        .split('. ')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .map((s) => s.endsWith('.') ? s : '$s.')
        .toList();
  }
}

class MealIngredient {
  final String mealId;
  final String ingredientId;
  final num quantity;
  final String unit;
  final double caloriesContribution;
  final double proteinContribution;
  final double carbContribution;
  final double fatContribution;
  final Ingredient ingredient;

  const MealIngredient({
    required this.mealId,
    required this.ingredientId,
    required this.quantity,
    required this.unit,
    required this.caloriesContribution,
    required this.proteinContribution,
    required this.carbContribution,
    required this.fatContribution,
    required this.ingredient,
  });

  // Two shapes come from the backend for the same conceptual data:
  //  - nested (meal detail endpoint): { quantity, unit, ingredient_id,
  //    calories_contribution, ..., ingredient: {...full ingredient...} }
  //  - flat (meal list/featured/recommended endpoints): { quantity, unit,
  //    id, name, emoji } with no nested "ingredient" object and no
  //    per-macro contribution fields.
  factory MealIngredient.fromJson(Map<String, dynamic> json) {
    final nested = json['ingredient'] as Map<String, dynamic>?;
    return MealIngredient(
      mealId: json['meal_id'] as String? ?? '',
      ingredientId:
          json['ingredient_id'] as String? ?? json['id'] as String? ?? '',
      quantity: json['quantity'] as num? ?? 0,
      unit: json['unit'] as String? ?? '',
      caloriesContribution:
          (json['calories_contribution'] as num? ?? 0).toDouble(),
      proteinContribution:
          (json['protein_contribution'] as num? ?? 0).toDouble(),
      carbContribution: (json['carb_contribution'] as num? ?? 0).toDouble(),
      fatContribution: (json['fat_contribution'] as num? ?? 0).toDouble(),
      ingredient: Ingredient.fromJson(nested ?? json),
    );
  }
}

class Ingredient {
  final String id;
  final String name;
  final String? emoji;
  final String? imageKey;
  final String? barcode;
  final String? brand;
  final double proteinPer100g;
  final double fatPer100g;
  final double carbsPer100g;
  final double caloriesPer100g;
  final double? fiberPer100g;
  final String ingredientTypeId;
  final String createdBy;

  const Ingredient({
    required this.id,
    required this.name,
    this.emoji,
    this.imageKey,
    this.barcode,
    this.brand,
    required this.proteinPer100g,
    required this.fatPer100g,
    required this.carbsPer100g,
    required this.caloriesPer100g,
    this.fiberPer100g,
    required this.ingredientTypeId,
    required this.createdBy,
  });

  factory Ingredient.fromJson(Map<String, dynamic> json) => Ingredient(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        emoji: json['emoji'] as String?,
        imageKey: json['image_key'] as String?,
        barcode: json['barcode'] as String?,
        brand: json['brand'] as String?,
        proteinPer100g: (json['protein_per_100g'] as num? ?? 0).toDouble(),
        fatPer100g: (json['fat_per_100g'] as num? ?? 0).toDouble(),
        carbsPer100g: (json['carbs_per_100g'] as num? ?? 0).toDouble(),
        caloriesPer100g: (json['calories_per_100g'] as num? ?? 0).toDouble(),
        fiberPer100g: (json['fiber_per_100g'] as num?)?.toDouble(),
        ingredientTypeId: json['ingredient_type_id'] as String? ?? '',
        createdBy: json['created_by'] as String? ?? '',
      );
}

class MealVisibility {
  final String mealId;
  final bool isPublic;
  final bool isApproved;
  final DateTime? updatedAt;

  const MealVisibility({
    required this.mealId,
    required this.isPublic,
    required this.isApproved,
    this.updatedAt,
  });

  factory MealVisibility.fromJson(Map<String, dynamic> json) => MealVisibility(
        mealId: json['meal_id'] as String? ?? '',
        isPublic: json['is_public'] as bool? ?? false,
        isApproved: json['is_approved'] as bool? ?? false,
        updatedAt: _parseDate(json['updated_at']),
      );
}

// ─── Helper types for the detail screen ──────────────────────────────────────

class NutritionInfo {
  final int calories;
  final int carbs;
  final int protein;
  final int fat;
  final int? fiber;

  const NutritionInfo({
    required this.calories,
    required this.carbs,
    required this.protein,
    required this.fat,
    this.fiber,
  });
}

class IngredientGroup {
  final String groupName;
  final List<String> items;

  const IngredientGroup({required this.groupName, required this.items});
}
