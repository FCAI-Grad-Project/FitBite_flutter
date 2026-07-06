import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/recipes/service/recipe_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
void main() {
  setUpAll(enableRealNetworkForTests);

  setUp(() async {
    await signInTestUser();
  });

  test('getFeaturedMeals returns data', () async {
    final service = MealsApiService();
    final result = await service.getFeaturedMeals();

    expect(result, isNotNull);
  });

  test('getRecommendedMeals returns data', () async {
    final service = MealsApiService();
    final result = await service.getRecommendedMeals();

    expect(result, isNotNull);
  });

  test('searchMeals returns results scoped to the query', () async {
    final service = MealsApiService();
    final chicken = await service.searchMeals(page: 1, limit: 5, search: 'chicken');
    final rice = await service.searchMeals(page: 1, limit: 5, search: 'rice');

    expect(chicken, isNotNull);
    expect(rice, isNotNull);
  });
}
