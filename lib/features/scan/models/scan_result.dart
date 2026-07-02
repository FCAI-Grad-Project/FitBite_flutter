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

  const DetectionItem({
    required this.name,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.grams,
    required this.confidence,
    required this.calPer100g,
  });

  factory DetectionItem.fromJson(Map<String, dynamic> json) => DetectionItem(
        name: json['name'] as String? ?? '',
        calories: (json['calories'] as num?)?.toDouble() ?? 0,
        proteinG: (json['protein_g'] as num?)?.toDouble() ?? 0,
        carbsG: (json['carbs_g'] as num?)?.toDouble() ?? 0,
        fatG: (json['fat_g'] as num?)?.toDouble() ?? 0,
        grams: (json['grams'] as num?)?.toDouble() ?? 0,
        confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
        calPer100g: (json['cal_per_100g'] as num?)?.toDouble() ?? 0,
      );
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

  factory FoodScanResult.fromMlResponse(Map<String, dynamic> json) =>
      FoodScanResult(
        items: (json['items'] as List? ?? [])
            .map((e) => DetectionItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        totalCalories: (json['total_calories'] as num?)?.toDouble() ?? 0,
        totalProteinG: (json['total_protein_g'] as num?)?.toDouble() ?? 0,
        totalCarbsG: (json['total_carbs_g'] as num?)?.toDouble() ?? 0,
        totalFatG: (json['total_fat_g'] as num?)?.toDouble() ?? 0,
        totalGrams: (json['total_grams'] as num?)?.toDouble() ?? 0,
      );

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
