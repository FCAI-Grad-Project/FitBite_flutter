import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/recipe_model.dart';
import '../service/recipe_service.dart';
import 'recipe_state.dart';

class MealsCubit extends Cubit<MealsState> {
  final MealsApiService service;

  final Map<String, MealsResponse> _typeCache = {};

  static const int _typePageLimit = 10;
  static const int _searchPageLimit = 10;

  // Bumped by every search()/goToSearchPage() call so a slower, older
  // request can tell it's been superseded and must not overwrite state
  // with its (now stale) results — without this, typing "chicken" then
  // quickly "chicken soup" could show "chicken"'s results/pagination if
  // its response happened to arrive after "chicken soup"'s.
  int _searchRequestId = 0;

  MealsCubit({required this.service}) : super(const MealsInitial());

  Future<void> loadMeals({
    MealTypeFilter initialType = MealTypeFilter.all,
  }) async {
    emit(const MealsLoading());
    try {
      final results = await Future.wait<Object>([
        service.getFeaturedMeals(),
        service.getRecommendedMeals(),
        _fetchTypePage(initialType, page: 1),
      ]);

      final featuredRes = results[0] as SimpleRecipesResponse;
      final recommendedRes = results[1] as SimpleRecipesResponse;
      final typeRes = results[2] as MealsResponse;

      emit(MealsLoaded(
        featuredMeals: featuredRes.meals,
        recommendedMeals: recommendedRes.meals,
        currentType: initialType,
        typeMeals: typeRes.data.meals,
        typeMeta: typeRes.data.meta,
      ));
    } catch (e) {
      emit(MealsError(e.toString()));
    }
  }

  Future<void> selectMealType(MealTypeFilter type) async {
    final current = state;
    if (current is! MealsLoaded) return;
    if (current.currentType == type) return;

    emit(current.copyWith(
      currentType: type,
      isTypeLoading: true,
      typeMeals: const [],
      typeCurrentPage: 1,
      clearTypeMeta: true,
    ));

    try {
      final res = await _fetchTypePage(type, page: 1);
      final latest = state;
      if (latest is! MealsLoaded) return;
      emit(latest.copyWith(
        typeMeals: res.data.meals,
        typeMeta: res.data.meta,
        typeCurrentPage: 1,
        isTypeLoading: false,
      ));
    } catch (e) {
      final latest = state;
      if (latest is MealsLoaded) emit(latest.copyWith(isTypeLoading: false));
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

  Future<void> loadMoreTypeMeals() async {
    final current = state;
    if (current is! MealsLoaded) return;
    if (current.isTypeLoading) return;
    final meta = current.typeMeta;
    if (meta == null || !meta.hasNext) return;

    final nextPage = current.typeCurrentPage + 1;
    emit(current.copyWith(isTypeLoading: true));

    try {
      final res = await _fetchTypePage(current.currentType, page: nextPage);
      final latest = state;
      if (latest is! MealsLoaded) return;
      emit(latest.copyWith(
        typeMeals: [...latest.typeMeals, ...res.data.meals],
        typeMeta: res.data.meta,
        typeCurrentPage: nextPage,
        isTypeLoading: false,
      ));
    } catch (e) {
      final latest = state;
      if (latest is MealsLoaded) emit(latest.copyWith(isTypeLoading: false));
      emit(MealsError(e.toString()));
    }
  }

  Future<MealsResponse> _fetchTypePage(MealTypeFilter type,
      {required int page}) async {
    final apiType = type.apiValue; // null for MealTypeFilter.all
    final cacheKey = '${apiType ?? "all"}-$page';
    final cached = _typeCache[cacheKey];
    if (cached != null) return cached;

    final res = await service.getMealsByType(
      type: apiType,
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

    final requestId = ++_searchRequestId;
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
      if (requestId != _searchRequestId) return; // superseded by a newer search
      final latest = state;
      if (latest is! MealsLoaded) return;
      emit(latest.copyWith(
        searchResults: res.data.meals,
        searchMeta: res.data.meta,
        isSearching: false,
      ));
    } catch (e) {
      if (requestId != _searchRequestId) return;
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

    final requestId = ++_searchRequestId;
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
      if (requestId != _searchRequestId) return;
      final latest = state;
      if (latest is! MealsLoaded) return;
      emit(latest.copyWith(
        searchResults: res.data.meals,
        searchMeta: res.data.meta,
        isSearching: false,
      ));
    } catch (e) {
      if (requestId != _searchRequestId) return;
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
