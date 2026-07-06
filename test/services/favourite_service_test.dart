import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/Log/services/favourite_service.dart';
import 'package:app/features/Log/services/meal_service.dart';
import 'package:app/features/Log/services/ingredient_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
///
/// Meal favourites use a throwaway meal created by the test (guaranteed to
/// start un-favourited). Ingredient favourites reuse a real seeded
/// ingredient, so the test normalizes it back to "not favourited" at the
/// end regardless of its starting state, rather than assuming it starts
/// clean.
void main() {
  setUpAll(enableRealNetworkForTests);

  setUp(() async {
    await signInTestUser();
  });

  test('addFavourite/removeFavourite are reflected on the next getFavourites read', () async {
    final favService = FavouriteService();
    final mealService = MealService();

    final created = await mealService.createMeal({
      'name': 'Unit test fav meal ${DateTime.now().millisecondsSinceEpoch}',
      'description': 'created by favourite_service_test.dart',
      'type': 'SNACK',
      'protein_grams': 5.0,
      'carb_grams': 5.0,
      'fat_grams': 5.0,
      'serving_size': 100.0,
      'serving_unit': 'g',
      'estimated_time_to_prepare_min': 1,
      'recipe_instructions': 'n/a',
      'is_public': false,
      'ingredients': <Map<String, dynamic>>[],
      'tag_ids': <String>[],
    });

    try {
      expect((await favService.getFavouriteMealIds()).contains(created.id), isFalse);

      await favService.addFavourite(created.id);
      expect((await favService.getFavouriteMealIds()).contains(created.id), isTrue);

      await favService.removeFavourite(created.id);
      expect((await favService.getFavouriteMealIds()).contains(created.id), isFalse);
    } finally {
      await mealService.deleteMeal(created.id);
    }
  });

  test('addIngredientFavourite/removeIngredientFavourite are reflected immediately', () async {
    final favService = FavouriteService();
    final ingredients = await IngredientService().getIngredients(page: 1, limit: 1);
    final ingredientId = ingredients.first.id;

    final alreadyFavourited =
        (await favService.getIngredientFavouriteIds()).contains(ingredientId);
    if (alreadyFavourited) {
      await favService.removeIngredientFavourite(ingredientId);
    }
    expect((await favService.getIngredientFavouriteIds()).contains(ingredientId), isFalse);

    await favService.addIngredientFavourite(ingredientId);
    expect((await favService.getIngredientFavouriteIds()).contains(ingredientId), isTrue);

    await favService.removeIngredientFavourite(ingredientId);
    expect((await favService.getIngredientFavouriteIds()).contains(ingredientId), isFalse);
  });
}
