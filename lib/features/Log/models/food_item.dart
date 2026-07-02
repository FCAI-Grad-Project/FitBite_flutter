class FoodItem {
  final String id;
  final String name;
  final double kcalPer100;
  final double carbsPer100;
  final double proteinPer100;
  final double fatPer100;
  final String unit;
  final String? emoji;
  final String? imageUrl;
  final String? typeName;
  final String? brand;
  bool isAdded;
  bool isStarred;
  double quantity;
  String? logId; // server-assigned log entry ID after logging
  String? logMealType; // meal type context when this item was added

  FoodItem({
    required this.id,
    required this.name,
    required this.kcalPer100,
    required this.carbsPer100,
    required this.proteinPer100,
    required this.fatPer100,
    required this.unit,
    this.emoji,
    this.imageUrl,
    this.typeName,
    this.brand,
    this.isAdded = false,
    this.isStarred = false,
    this.quantity = 100.0,
    this.logId,
    this.logMealType,
  });

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as Map<String, dynamic>?;
    final rawUnit = (json['unit'] as String? ?? 'g');
    // Strip numeric prefixes like "100g" → "g", "100ml" → "ml"
    final strippedUnit = rawUnit.replaceAll(RegExp(r'^\d+'), '');
    final unit = strippedUnit.isNotEmpty ? strippedUnit : 'g';
    return FoodItem(
      id: (json['id'] ?? '').toString(),
      name: json['name'] ?? '',
      kcalPer100: (json['calories_per_100g'] ?? 0).toDouble(),
      carbsPer100: (json['carbs_per_100g'] ?? 0).toDouble(),
      proteinPer100: (json['protein_per_100g'] ?? 0).toDouble(),
      fatPer100: (json['fat_per_100g'] ?? 0).toDouble(),
      unit: unit,
      emoji: json['emoji'] as String?,
      imageUrl: json['image_url'] as String?,
      typeName: type?['name'] as String?,
      brand: json['brand'] as String?,
      isAdded: json['is_added'] ?? false,
      isStarred: json['is_starred'] ?? false,
      quantity: (json['quantity'] ?? 100.0).toDouble(),
    );
  }

  // Calculation helpers
  double scaledKcal(double qty) => kcalPer100 * qty / 100;
  double scaledCarbs(double qty) => carbsPer100 * qty / 100;
  double scaledProtein(double qty) => proteinPer100 * qty / 100;
  double scaledFat(double qty) => fatPer100 * qty / 100;
}
