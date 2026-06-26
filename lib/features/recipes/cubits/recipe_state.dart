import '../models/recipe_model.dart';

enum MealTypeFilter { all, breakfast, lunch, dinner, snack }

extension MealTypeFilterX on MealTypeFilter {
  String? get apiValue {
    switch (this) {
      case MealTypeFilter.all:
        return null;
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

  String get label {
    switch (this) {
      case MealTypeFilter.all:
        return 'All';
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
}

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
  final List<Meal> featuredMeals;
  final bool isFeaturedLoading;

  final List<Meal> recommendedMeals;
  final MetaInfo? recommendedMeta;
  final bool isRecommendedLoading;

  final MealTypeFilter currentType;
  final List<Meal> typeMeals;
  final MetaInfo? typeMeta;
  final int typeCurrentPage;
  final bool isTypeLoading;

  final MealSearchFilters activeFilters;
  final List<Meal> searchResults;
  final MetaInfo? searchMeta;
  final bool isSearching;

  const MealsLoaded({
    this.featuredMeals = const [],
    this.isFeaturedLoading = false,
    this.recommendedMeals = const [],
    this.recommendedMeta,
    this.isRecommendedLoading = false,
    required this.currentType,
    required this.typeMeals,
    this.typeMeta,
    this.typeCurrentPage = 1,
    this.isTypeLoading = false,
    this.activeFilters = const MealSearchFilters(),
    this.searchResults = const [],
    this.searchMeta,
    this.isSearching = false,
  });

  MealsLoaded copyWith({
    List<Meal>? featuredMeals,
    bool? isFeaturedLoading,
    List<Meal>? recommendedMeals,
    MetaInfo? recommendedMeta,
    bool? isRecommendedLoading,
    MealTypeFilter? currentType,
    List<Meal>? typeMeals,
    MetaInfo? typeMeta,
    int? typeCurrentPage,
    bool? isTypeLoading,
    MealSearchFilters? activeFilters,
    List<Meal>? searchResults,
    MetaInfo? searchMeta,
    bool? isSearching,
    bool clearTypeMeta = false,
  }) {
    return MealsLoaded(
      featuredMeals: featuredMeals ?? this.featuredMeals,
      isFeaturedLoading: isFeaturedLoading ?? this.isFeaturedLoading,
      recommendedMeals: recommendedMeals ?? this.recommendedMeals,
      recommendedMeta: recommendedMeta ?? this.recommendedMeta,
      isRecommendedLoading: isRecommendedLoading ?? this.isRecommendedLoading,
      currentType: currentType ?? this.currentType,
      typeMeals: typeMeals ?? this.typeMeals,
      typeMeta: clearTypeMeta ? null : (typeMeta ?? this.typeMeta),
      typeCurrentPage: typeCurrentPage ?? this.typeCurrentPage,
      isTypeLoading: isTypeLoading ?? this.isTypeLoading,
      activeFilters: activeFilters ?? this.activeFilters,
      searchResults: searchResults ?? this.searchResults,
      searchMeta: searchMeta ?? this.searchMeta,
      isSearching: isSearching ?? this.isSearching,
    );
  }
}
