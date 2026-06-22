// ─── meals_state.dart ──────────────────────────────────────────────────────

import '../models/recipe_model.dart';
/// The 4 meal-time buckets the arrow on the home screen cycles through.
enum MealTypeFilter { breakfast, lunch, dinner, snack }

extension MealTypeFilterX on MealTypeFilter {
  /// Exact value as it appears in the backend's `type` field.
  String get apiValue {
    switch (this) {
      case MealTypeFilter.breakfast:
        return 'BREAKFAST';
      case MealTypeFilter.lunch:
        return 'LUNCH';
      case MealTypeFilter.dinner:
        return 'DINNER';
      case MealTypeFilter.snack:
        return 'SNACK';
    }
  }

  /// Label shown in the UI section title.
  String get label {
    switch (this) {
      case MealTypeFilter.breakfast:
        return 'Breakfast';
      case MealTypeFilter.lunch:
        return 'Lunch';
      case MealTypeFilter.dinner:
        return 'Dinner';
      case MealTypeFilter.snack:
        return 'Snack';
    }
  }

  /// What the arrow moves to next (cyclic: breakfast → lunch → dinner → snack → breakfast).
  MealTypeFilter get next {
    const order = [
      MealTypeFilter.breakfast,
      MealTypeFilter.lunch,
      MealTypeFilter.dinner,
      MealTypeFilter.snack,
    ];
    final i = order.indexOf(this);
    return order[(i + 1) % order.length];
  }
}

/// Filters currently applied in the search/filter panel.
/// Kept as a small value object so the UI can read back "what's active"
/// (e.g. to show selected chips) without re-deriving it from elsewhere.
class MealSearchFilters {
  final String? search;
  final List<String> ingredients;
  final List<String> tags;
  final double? minCoverage;

  const MealSearchFilters({
    this.search,
    this.ingredients = const [],
    this.tags = const [],
    this.minCoverage,
  });

  bool get isEmpty =>
      (search == null || search!.trim().isEmpty) &&
          ingredients.isEmpty &&
          tags.isEmpty &&
          minCoverage == null;

  MealSearchFilters copyWith({
    String? search,
    List<String>? ingredients,
    List<String>? tags,
    double? minCoverage,
    bool clearMinCoverage = false,
  }) {
    return MealSearchFilters(
      search: search ?? this.search,
      ingredients: ingredients ?? this.ingredients,
      tags: tags ?? this.tags,
      minCoverage:
      clearMinCoverage ? null : (minCoverage ?? this.minCoverage),
    );
  }
}

abstract class MealsState {
  const MealsState();
}

class MealsInitial extends MealsState {
  const MealsInitial();
}

class MealsLoading extends MealsState {
  const MealsLoading();
}

class MealsError extends MealsState {
  final String message;
  const MealsError(this.message);
}

class MealsLoaded extends MealsState {
  // ── "Recommended for you" section (no type filter, own pagination) ────
  /// Current page of recommended meals.
  final List<Meal> recommendedMeals;

  /// Pagination info for the recommended section.
  final MetaInfo? recommendedMeta;

  /// True while a recommended-section request is in flight.
  final bool isRecommendedLoading;

  // ── Bottom section: Breakfast/Lunch/Dinner/Snack (server-side `type`) ──
  /// Which meal-time bucket the bottom half is currently showing.
  final MealTypeFilter currentType;

  /// Meals for [currentType], current page only (no auto-loading).
  final List<Meal> typeMeals;

  /// Pagination info for the bottom section, null while first load is in
  /// flight for a given type.
  final MetaInfo? typeMeta;

  /// True while a type-section request is in flight (e.g. right after the
  /// arrow is tapped and it's not a cached type yet).
  final bool isTypeLoading;

  // ── Top section: search/filter panel results ───────────────────────────
  /// Filters currently applied (so the UI can reflect selected chips, etc).
  final MealSearchFilters activeFilters;

  /// Search results for the current page. Empty + activeFilters.isEmpty
  /// means "no search has been run yet" (top section can show a default
  /// view, e.g. all meals or a recommended set - screen's choice).
  final List<Meal> searchResults;

  /// Pagination info for the search results, null if no search has run yet.
  final MetaInfo? searchMeta;

  /// True while a search request is in flight.
  final bool isSearching;

  const MealsLoaded({
    this.recommendedMeals = const [],
    this.recommendedMeta,
    this.isRecommendedLoading = false,
    required this.currentType,
    required this.typeMeals,
    this.typeMeta,
    this.isTypeLoading = false,
    this.activeFilters = const MealSearchFilters(),
    this.searchResults = const [],
    this.searchMeta,
    this.isSearching = false,
  });

  MealsLoaded copyWith({
    List<Meal>? recommendedMeals,
    MetaInfo? recommendedMeta,
    bool? isRecommendedLoading,
    MealTypeFilter? currentType,
    List<Meal>? typeMeals,
    MetaInfo? typeMeta,
    bool? isTypeLoading,
    MealSearchFilters? activeFilters,
    List<Meal>? searchResults,
    MetaInfo? searchMeta,
    bool? isSearching,
  }) {
    return MealsLoaded(
      recommendedMeals: recommendedMeals ?? this.recommendedMeals,
      recommendedMeta: recommendedMeta ?? this.recommendedMeta,
      isRecommendedLoading:
      isRecommendedLoading ?? this.isRecommendedLoading,
      currentType: currentType ?? this.currentType,
      typeMeals: typeMeals ?? this.typeMeals,
      typeMeta: typeMeta ?? this.typeMeta,
      isTypeLoading: isTypeLoading ?? this.isTypeLoading,
      activeFilters: activeFilters ?? this.activeFilters,
      searchResults: searchResults ?? this.searchResults,
      searchMeta: searchMeta ?? this.searchMeta,
      isSearching: isSearching ?? this.isSearching,
    );
  }
}
