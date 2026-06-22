// ─── meals_cubit.dart ──────────────────────────────────────────────────────
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/recipe_model.dart';
import '../service/recipe_service.dart';
 import 'recipe_state.dart';


import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/recipe_model.dart';
import '../service/recipe_service.dart';
import 'recipe_state.dart';

class MealsCubit extends Cubit<MealsState> {
  final MealsApiService service;

  final Map<String, MealsResponse> _typeCache = {};

  static const int _typePageLimit = 20;
  static const int _searchPageLimit = 10;

  MealsCubit({required this.service}) : super(const MealsInitial());

  static const int _recommendedPageLimit = 10;

  Future<void> loadMeals({
    MealTypeFilter initialType = MealTypeFilter.breakfast,
  }) async {
    emit(const MealsLoading());
    try {
      final results = await Future.wait([
        service.getRecommendedMeals(page: 1, limit: _recommendedPageLimit),
        _fetchTypePage(initialType, page: 1),
      ]);
      final recommendedRes = results[0];
      final typeRes = results[1];

      emit(MealsLoaded(
        recommendedMeals: recommendedRes.data.meals,
        recommendedMeta: recommendedRes.data.meta,
        currentType: initialType,
        typeMeals: typeRes.data.meals,
        typeMeta: typeRes.data.meta,
      ));
    } catch (e) {
      emit(MealsError(e.toString()));
    }
  }

  Future<void> goToRecommendedPage(int page) async {
    final current = state;
    if (current is! MealsLoaded) return;

    emit(current.copyWith(isRecommendedLoading: true));
    try {
      final res = await service.getRecommendedMeals(
        page: page,
        limit: _recommendedPageLimit,
      );
      final latest = state;
      if (latest is! MealsLoaded) return;
      emit(latest.copyWith(
        recommendedMeals: res.data.meals,
        recommendedMeta: res.data.meta,
        isRecommendedLoading: false,
      ));
    } catch (e) {
      final latest = state;
      if (latest is MealsLoaded) {
        emit(latest.copyWith(isRecommendedLoading: false));
      }
      emit(MealsError(e.toString()));
    }
  }

  Future<void> nextMealType() async {
    final current = state;
    if (current is! MealsLoaded) return;

    final nextType = current.currentType.next;
    emit(current.copyWith(isTypeLoading: true));

    try {
      final res = await _fetchTypePage(nextType, page: 1);
      final latest = state;
      if (latest is! MealsLoaded) return;
      emit(latest.copyWith(
        currentType: nextType,
        typeMeals: res.data.meals,
        typeMeta: res.data.meta,
        isTypeLoading: false,
      ));
    } catch (e) {
      final latest = state;
      if (latest is MealsLoaded) {
        emit(latest.copyWith(isTypeLoading: false));
      }
      emit(MealsError(e.toString()));
    }
  }

  Future<void> goToTypePage(int page) async {
    final current = state;
    if (current is! MealsLoaded) return;

    emit(current.copyWith(isTypeLoading: true));
    try {
      final res = await _fetchTypePage(current.currentType, page: page);
      final latest = state;
      if (latest is! MealsLoaded) return;
      emit(latest.copyWith(
        typeMeals: res.data.meals,
        typeMeta: res.data.meta,
        isTypeLoading: false,
      ));
    } catch (e) {
      final latest = state;
      if (latest is MealsLoaded) {
        emit(latest.copyWith(isTypeLoading: false));
      }
      emit(MealsError(e.toString()));
    }
  }

  Future<MealsResponse> _fetchTypePage(MealTypeFilter type,
      {required int page}) async {
    final cacheKey = '${type.apiValue}-$page';
    final cached = _typeCache[cacheKey];
    if (cached != null) return cached;

    final res = await service.getMealsByType(
      type: type.apiValue,
      page: page,
      limit: _typePageLimit,
    );
    _typeCache[cacheKey] = res;
    return res;
  }

  Future<void> search({
    String? name,
    List<String>? ingredients,
    List<String>? tags,
    double? minCoverage,
  }) async {
    final current = state;
    if (current is! MealsLoaded) return;

    final filters = MealSearchFilters(
      search: name,
      ingredients: ingredients ?? const [],
      tags: tags ?? const [],
      minCoverage: minCoverage,
    );

    emit(current.copyWith(isSearching: true, activeFilters: filters));

    try {
      final res = await service.searchMeals(
        page: 1,
        limit: _searchPageLimit,
        search: filters.search,
        ingredients: filters.ingredients,
        tags: filters.tags,
        minCoverage: filters.minCoverage,
      );
      final latest = state;
      if (latest is! MealsLoaded) return;
      emit(latest.copyWith(
        searchResults: res.data.meals,
        searchMeta: res.data.meta,
        isSearching: false,
      ));
    } catch (e) {
      final latest = state;
      if (latest is MealsLoaded) {
        emit(latest.copyWith(isSearching: false));
      }
      emit(MealsError(e.toString()));
    }
  }

  Future<void> goToSearchPage(int page) async {
    final current = state;
    if (current is! MealsLoaded) return;
    if (current.activeFilters.isEmpty) return;

    emit(current.copyWith(isSearching: true));

    try {
      final res = await service.searchMeals(
        page: page,
        limit: _searchPageLimit,
        search: current.activeFilters.search,
        ingredients: current.activeFilters.ingredients,
        tags: current.activeFilters.tags,
        minCoverage: current.activeFilters.minCoverage,
      );
      final latest = state;
      if (latest is! MealsLoaded) return;
      emit(latest.copyWith(
        searchResults: res.data.meals,
        searchMeta: res.data.meta,
        isSearching: false,
      ));
    } catch (e) {
      final latest = state;
      if (latest is MealsLoaded) {
        emit(latest.copyWith(isSearching: false));
      }
      emit(MealsError(e.toString()));
    }
  }

  void clearSearch() {
    final current = state;
    if (current is! MealsLoaded) return;
    emit(current.copyWith(
      activeFilters: const MealSearchFilters(),
      searchResults: const [],
      searchMeta: null,
    ));
  }
}