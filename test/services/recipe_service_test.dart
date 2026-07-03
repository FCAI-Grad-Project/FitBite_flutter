import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/recipes/service/recipe_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
///
/// Recipes are curated/global content with no write methods on this
/// service, so caching here is permanent for the app session — these tests
/// only need to prove caching, not invalidation.
void main() {
  setUpAll(enableRealNetworkForTests);

  setUp(() async {
    MealsApiService.clearCache();
    await signInTestUser();
  });

  test('getFeaturedMeals caches — second call returns the identical instance', () async {
    final service = MealsApiService();
    final first = await service.getFeaturedMeals();
    final second = await service.getFeaturedMeals();

    expect(identical(first, second), isTrue);
  });

  test('getRecommendedMeals caches — second call returns the identical instance', () async {
    final service = MealsApiService();
    final first = await service.getRecommendedMeals();
    final second = await service.getRecommendedMeals();

    expect(identical(first, second), isTrue);
  });

  test('getMealsByType caches per query — same query returns the identical instance', () async {
    final service = MealsApiService();
    final first = await service.getMealsByType(page: 1, limit: 5);
    final second = await service.getMealsByType(page: 1, limit: 5);

    expect(identical(first, second), isTrue);
  });

  test('getMealsByType treats a different query as a cache miss', () async {
    final service = MealsApiService();
    final page1 = await service.getMealsByType(page: 1, limit: 5);
    final page2 = await service.getMealsByType(page: 2, limit: 5);

    expect(identical(page1, page2), isFalse);
  });

  test('searchMeals shares the paged cache, keyed by its full query', () async {
    final service = MealsApiService();
    final first = await service.searchMeals(page: 1, limit: 5, search: 'chicken');
    final second = await service.searchMeals(page: 1, limit: 5, search: 'chicken');
    final different = await service.searchMeals(page: 1, limit: 5, search: 'rice');

    expect(identical(first, second), isTrue);
    expect(identical(first, different), isFalse);
  });

  test('clearCache forces a fresh fetch for all three caches', () async {
    final service = MealsApiService();
    final featured = await service.getFeaturedMeals();
    final recommended = await service.getRecommendedMeals();
    final paged = await service.getMealsByType(page: 1, limit: 5);

    MealsApiService.clearCache();

    final featured2 = await service.getFeaturedMeals();
    final recommended2 = await service.getRecommendedMeals();
    final paged2 = await service.getMealsByType(page: 1, limit: 5);

    expect(identical(featured, featured2), isFalse);
    expect(identical(recommended, recommended2), isFalse);
    expect(identical(paged, paged2), isFalse);
  });
}
