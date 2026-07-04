class MealPlan {
  final String id;
  final String name;
  final String description;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime createdAt;
  final int? mealCount;

  MealPlan({
    required this.id,
    required this.name,
    required this.description,
    required this.startDate,
    required this.endDate,
    required this.createdAt,
    this.mealCount,
  });

  factory MealPlan.fromJson(Map<String, dynamic> json) {
    return MealPlan(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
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
  final String? imageUrl;
  final String? emoji;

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
    this.imageUrl,
    this.emoji,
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
      imageUrl: () {
        final r = (json['photo_url'] ?? json['image_url'])?.toString();
        return (r != null && (r.startsWith('http://') || r.startsWith('https://'))) ? r : null;
      }(),
      emoji: () {
        final r = (json['photo_url'] ?? json['image_url'])?.toString();
        final isUrl = r != null && (r.startsWith('http://') || r.startsWith('https://'));
        return json['emoji']?.toString() ?? (!isUrl ? r : null);
      }(),
    );
  }
}

class MealPlanEntry {
  final String id;
  final String mealId;
  final String plannedDate;
  final String mealType;
  final String? mealName;
  final int? mealCalories;
  final String? imageUrl;
  final String? emoji;

  MealPlanEntry({
    required this.id,
    required this.mealId,
    required this.plannedDate,
    required this.mealType,
    this.mealName,
    this.mealCalories,
    this.imageUrl,
    this.emoji,
  });

  factory MealPlanEntry.fromJson(Map<String, dynamic> json) {
    String? mealName;
    int? mealCalories;
    String mealId = json['meal_id']?.toString() ?? '';
    String? imageUrl;
    String? emoji;

    final meal = json['meal'];
    if (meal is Map) {
      mealName = meal['name']?.toString();
      if (mealId.isEmpty) mealId = meal['id']?.toString() ?? '';
      final protein = (meal['protein_grams'] as num? ?? 0).toDouble();
      final carbs = (meal['carb_grams'] as num? ?? 0).toDouble();
      final fat = (meal['fat_grams'] as num? ?? 0).toDouble();
      mealCalories = (protein * 4 + carbs * 4 + fat * 9).toInt();
      final rawImg = (meal['photo_url'] ?? meal['image_url'])?.toString();
      final isUrl = rawImg != null && (rawImg.startsWith('http://') || rawImg.startsWith('https://'));
      imageUrl = isUrl ? rawImg : null;
      emoji = meal['emoji']?.toString() ?? (!isUrl ? rawImg : null);
    }

    return MealPlanEntry(
      id: json['id'] ?? '',
      mealId: mealId,
      plannedDate: json['planned_date'] ?? '',
      mealType: json['meal_type'] ?? '',
      mealName: mealName,
      mealCalories: mealCalories,
      imageUrl: imageUrl,
      emoji: emoji,
    );
  }
}

// True if two inclusive date ranges (compared by calendar day, ignoring
// time-of-day) share at least one day.
bool dateRangesOverlap(DateTime aStart, DateTime aEnd, DateTime bStart, DateTime bEnd) {
  DateTime d(DateTime x) => DateTime(x.year, x.month, x.day);
  final as = d(aStart), ae = d(aEnd), bs = d(bStart), be = d(bEnd);
  return !ae.isBefore(bs) && !be.isBefore(as);
}

// Map<date, Map<mealType, List<SuggestedMeal>>>
typedef MealPlanSuggestions = Map<String, Map<String, List<SuggestedMeal>>>;

MealPlanSuggestions parseSuggestions(Map<String, dynamic> data) {
  final result = <String, Map<String, List<SuggestedMeal>>>{};
  for (final dateEntry in data.entries) {
    // Normalize to YYYY-MM-DD in case the API returns full ISO timestamps
    final raw = dateEntry.key;
    final date = raw.length > 10 ? raw.substring(0, 10) : raw;
    final dayData = dateEntry.value;
    if (dayData is! Map) continue;
    final dayMap = <String, List<SuggestedMeal>>{};
    for (final typeEntry in dayData.entries) {
      final mealType = typeEntry.key.toUpperCase();
      final meals = typeEntry.value;
      // API can return a single meal object OR a list of meal objects per slot
      List<dynamic> rawList = const [];
      if (meals is List) {
        rawList = meals;
      } else if (meals is Map) {
        // Try common wrapper keys first
        bool found = false;
        for (final k in ['suggestions', 'meals', 'data', 'items']) {
          final v = meals[k];
          if (v is List) { rawList = v; found = true; break; }
        }
        // If no wrapper key, the Map IS the single meal — wrap it
        if (!found) rawList = [meals];
      }
      final parsed = <SuggestedMeal>[];
      for (final m in rawList) {
        if (m is Map) {
          try {
            parsed.add(SuggestedMeal.fromJson(
                m.map((k, v) => MapEntry(k.toString(), v))));
          } catch (_) {}
        }
      }
      dayMap[mealType] = parsed;
    }
    result[date] = dayMap;
  }
  return result;
}
