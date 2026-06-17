// ─── meals_cubit.dart ──────────────────────────────────────────────────────
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/recipe_model.dart';
import '../service/recipe_service.dart';
 import 'recipe_state.dart';

class MealsCubit extends Cubit<MealsState> {
  final MealsApiService _service;

  /// Cache of already-fetched type-section pages, keyed by
  /// "TYPE-page" (e.g. "BREAKFAST-1") so re-visiting a type/page combo in
  /// the same session doesn't re-hit the API.
  final Map<String, MealsResponse> _typeCache = {};

  static const int _typePageLimit = 20;
  static const int _searchPageLimit = 10;

  MealsCubit(this._service) : super(const MealsInitial());

  // ── "Recommended for you" section ──────────────────────────────────────

  static const int _recommendedPageLimit = 10;

  /// Initial load - call once when the screen opens. Loads the first page
  /// of "Recommended for you" AND the default type's first page, in
  /// parallel. Search results stay empty until the user actually searches.
  Future<void> loadMeals({
    MealTypeFilter initialType = MealTypeFilter.breakfast,
  }) async {
    emit(const MealsLoading());
    try {
      final results = await Future.wait([
        _service.getRecommendedMeals(page: 1, limit: _recommendedPageLimit),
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

  /// Explicit pagination for "Recommended for you". Goes to a specific page.
  Future<void> goToRecommendedPage(int page) async {
    final current = state;
    if (current is! MealsLoaded) return;

    emit(current.copyWith(isRecommendedLoading: true));
    try {
      final res = await _service.getRecommendedMeals(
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

  // ── Bottom section: Breakfast/Lunch/Dinner/Snack ──────────────────────

  /// Called when the user taps the arrow next to the bottom section title.
  /// Cycles breakfast → lunch → dinner → snack → breakfast.
  /// Always page 1 of the new type. Uses cache if that type/page was
  /// already fetched this session, otherwise calls the API.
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

  /// Explicit pagination for the bottom section (if you add page
  /// controls there too). Goes to a specific page of the current type.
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

    final res = await _service.getMealsByType(
      type: type.apiValue,
      page: page,
      limit: _typePageLimit,
    );
    _typeCache[cacheKey] = res;
    return res;
  }

  // ── Top section: search/filter panel ───────────────────────────────────

  /// Runs (or re-runs) a search combining all filters in one request.
  /// Always resets to page 1 - call this when the user taps "بحث".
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
      final res = await _service.searchMeals(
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

  /// Explicit pagination for search results - call from "next page" /
  /// "previous page" buttons or page-number taps. Re-sends the same
  /// active filters with a different `page`.
  Future<void> goToSearchPage(int page) async {
    final current = state;
    if (current is! MealsLoaded) return;
    if (current.activeFilters.isEmpty) return; // nothing to paginate

    emit(current.copyWith(isSearching: true));

    try {
      final res = await _service.searchMeals(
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

  /// Clears the search/filters and empties the search results. The bottom
  /// type-section is untouched.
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
