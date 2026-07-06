/// A single food item detected by the ML model.
class DetectionItem {
  final String name;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double grams;
  final double confidence;
  final double calPer100g;
  // "weight" (estimated via area/container/reference) or "count" (discrete
  // items like eggs) — mirrors the ML worker's MlDetectionItemSchema.mode.
  // Drives whether the result/edit UI works in grams or in piece counts.
  final String mode;
  final double count;
  final String? estimationMethod;
  // Catalog match resolved server-side (FoodDetectionKeyMapping), not a
  // client-side text search — logging must use these ids so what gets
  // logged is the same food/nutrition data shown in the detection result.
  final String? ingredientId;
  final String? mealId;
  final double? mealServingSize;
  final String? mealServingUnit;

  const DetectionItem({
    required this.name,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.grams,
    required this.confidence,
    required this.calPer100g,
    required this.mode,
    required this.count,
    this.estimationMethod,
    this.ingredientId,
    this.mealId,
    this.mealServingSize,
    this.mealServingUnit,
  });

  bool get isCountBased => mode == 'count';

  factory DetectionItem.fromJson(
    Map<String, dynamic> json, {
    Map<String, dynamic>? resolved,
  }) {
    final meal = resolved?['meal'] as Map<String, dynamic>?;
    return DetectionItem(
      name: json['name'] as String? ?? '',
      calories: (json['calories'] as num?)?.toDouble() ?? 0,
      proteinG: (json['protein_g'] as num?)?.toDouble() ?? 0,
      carbsG: (json['carbs_g'] as num?)?.toDouble() ?? 0,
      fatG: (json['fat_g'] as num?)?.toDouble() ?? 0,
      grams: (json['grams'] as num?)?.toDouble() ?? 0,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
      calPer100g: (json['cal_per_100g'] as num?)?.toDouble() ?? 0,
      mode: json['mode'] as String? ?? 'weight',
      count: (json['count'] as num?)?.toDouble() ?? 0,
      estimationMethod: json['estimation_method'] as String?,
      ingredientId: resolved?['ingredient_id'] as String?,
      mealId: resolved?['meal_id'] as String?,
      mealServingSize: (meal?['serving_size'] as num?)?.toDouble(),
      mealServingUnit: meal?['serving_unit'] as String?,
    );
  }
}

/// Aggregated result from the ML detection API (ml_response field).
class FoodScanResult {
  final List<DetectionItem> items;
  final double totalCalories;
  final double totalProteinG;
  final double totalCarbsG;
  final double totalFatG;
  final double totalGrams;

  const FoodScanResult({
    required this.items,
    required this.totalCalories,
    required this.totalProteinG,
    required this.totalCarbsG,
    required this.totalFatG,
    required this.totalGrams,
  });

  // [resolvedItems] is the API's `data.items` (server-resolved catalog
  // matches), aligned by index with `ml_response.items` since both are built
  // from the same ordered ML item list — see DetectionService.process_ml_result.
  factory FoodScanResult.fromMlResponse(
    Map<String, dynamic> json, {
    List<dynamic>? resolvedItems,
  }) {
    final rawItems = json['items'] as List? ?? [];
    return FoodScanResult(
        items: List.generate(rawItems.length, (i) {
          final resolved = (resolvedItems != null && i < resolvedItems.length)
              ? resolvedItems[i] as Map<String, dynamic>
              : null;
          return DetectionItem.fromJson(rawItems[i] as Map<String, dynamic>,
              resolved: resolved);
        }),
        totalCalories: (json['total_calories'] as num?)?.toDouble() ?? 0,
        totalProteinG: (json['total_protein_g'] as num?)?.toDouble() ?? 0,
        totalCarbsG: (json['total_carbs_g'] as num?)?.toDouble() ?? 0,
        totalFatG: (json['total_fat_g'] as num?)?.toDouble() ?? 0,
        totalGrams: (json['total_grams'] as num?)?.toDouble() ?? 0,
      );
  }

  String get primaryName => items.isNotEmpty ? items.first.name : 'Unknown';
}

/// A detection record returned by the history endpoint.
class DetectionRecord {
  final String id;
  final String status;
  final FoodScanResult? result;
  final DateTime createdAt;
  final DateTime? completedAt;

  const DetectionRecord({
    required this.id,
    required this.status,
    this.result,
    required this.createdAt,
    this.completedAt,
  });

  factory DetectionRecord.fromJson(Map<String, dynamic> json) => DetectionRecord(
        id: json['id'] as String,
        status: json['status'] as String,
        result: json['ml_response'] is Map
            ? FoodScanResult.fromMlResponse(
                json['ml_response'] as Map<String, dynamic>)
            : null,
        createdAt: DateTime.parse(json['created_at'] as String),
        completedAt: json['completed_at'] != null
            ? DateTime.parse(json['completed_at'] as String)
            : null,
      );
}
