/// Ingredient-specific measurable unit (e.g. "1 cup" = 195g of rice).
/// Mirrors the backend's IngredientPortionResp.
class Portion {
  final String id;
  final String unit;
  final double gramWeight;

  const Portion({required this.id, required this.unit, required this.gramWeight});

  factory Portion.fromJson(Map<String, dynamic> json) => Portion(
        id: (json['id'] ?? '').toString(),
        unit: (json['unit'] ?? '').toString(),
        gramWeight: (json['gram_weight'] ?? 0).toDouble(),
      );
}

/// Universal mass units that convert to grams by a fixed factor, independent
/// of the ingredient. Mirrors the backend's MASS_UNIT_TO_GRAMS.
const Map<String, double> massUnitToGrams = {
  'g': 1,
  'kg': 1000,
  'oz': 28.3495,
  'lb': 453.592,
};

class FoodItem {
  final String id;
  final String name;
  final double kcalPer100;
  final double carbsPer100;
  final double proteinPer100;
  final double fatPer100;
  String unit;
  final List<Portion> portions;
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
    this.portions = const [],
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
    // GET /api/ingredients (list) returns raw "portions"; GET
    // /api/ingredients/:id (single) strips that and returns "serving_options"
    // instead (mass units + portions merged, same {id, unit, gram_weight}
    // shape) — without this fallback, single-item fetches silently lose the
    // per-ingredient portions needed to convert units like "pcs" to grams.
    final rawPortions = (json['portions'] ?? json['serving_options']) as List<dynamic>?;
    // The backend sometimes reuses the "image_url" field to carry an emoji
    // character instead of a real link, so only treat it as a network image
    // when it actually looks like one; otherwise fall back to it as emoji.
    final rawImg = json['image_url'] as String?;
    final isNetworkUrl =
        rawImg != null && (rawImg.startsWith('http://') || rawImg.startsWith('https://'));
    return FoodItem(
      id: (json['id'] ?? '').toString(),
      name: json['name'] ?? '',
      kcalPer100: (json['calories_per_100g'] ?? 0).toDouble(),
      carbsPer100: (json['carbs_per_100g'] ?? 0).toDouble(),
      proteinPer100: (json['protein_per_100g'] ?? 0).toDouble(),
      fatPer100: (json['fat_per_100g'] ?? 0).toDouble(),
      unit: unit,
      portions: rawPortions == null
          ? const []
          : rawPortions
              .map((p) => Portion.fromJson(p as Map<String, dynamic>))
              .toList(),
      emoji: (json['emoji'] as String?) ?? (!isNetworkUrl ? rawImg : null),
      imageUrl: isNetworkUrl ? rawImg : null,
      typeName: type?['name'] as String?,
      brand: json['brand'] as String?,
      isAdded: json['is_added'] ?? false,
      isStarred: json['is_starred'] ?? false,
      quantity: (json['quantity'] ?? 100.0).toDouble(),
    );
  }

  /// All unit strings this ingredient can actually be logged with: the fixed
  /// mass units (always valid) plus whatever per-ingredient portions the
  /// backend returned. Mirrors the backend's resolveGrams() resolution order.
  List<String> get availableUnits => [
        ...massUnitToGrams.keys,
        ...portions.map((p) => p.unit).where((u) => !massUnitToGrams.containsKey(u)),
      ];

  /// Converts a (quantity, unit) pair into grams, the same way the backend's
  /// resolveGrams() does: fixed factor for mass units, else a matching
  /// per-ingredient portion's gram_weight. Returns null if the unit isn't
  /// valid for this ingredient.
  double? gramsFor(double qty, String unit) {
    final massFactor = massUnitToGrams[unit];
    if (massFactor != null) return qty * massFactor;
    for (final portion in portions) {
      if (portion.unit == unit) return qty * portion.gramWeight;
    }
    return null;
  }

  // Calculation helpers
  double scaledKcal(double qty) => kcalPer100 * qty / 100;
  double scaledCarbs(double qty) => carbsPer100 * qty / 100;
  double scaledProtein(double qty) => proteinPer100 * qty / 100;
  double scaledFat(double qty) => fatPer100 * qty / 100;
}
