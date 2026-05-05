import 'package:flutter/material.dart';
import '../models/recipe_model.dart';
import '../themes/recipe_theme.dart';
import '../widgets/recipe_widgets.dart';
import 'recipe_detail_screen.dart';

class RecipesScreen extends StatelessWidget {
  const RecipesScreen({super.key});

  List<Recipe> _byCategory(String cat) =>
      sampleRecipes.where((r) => r.category == cat).toList();

  void _openDetail(BuildContext context, Recipe recipe) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipe: recipe)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recommended = _byCategory('Recommended');
    final breakfast = _byCategory('Breakfast');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  children: [
                    const Text('Recipes', style: AppTextStyles.h1),
                    const Spacer(),
                    const RecipeSearchBar(),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('Recommended for you', style: AppTextStyles.h2),
                        const Spacer(),
                        GestureDetector(
                          onTap: () {},
                          child: const Text(
                            'See all',
                            style: TextStyle(
                                fontSize: 13,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Based on your daily goal: 1,850 kcal',
                      style: TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                 height: 270,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: recommended.length,
                  itemBuilder: (_, i) => FeaturedRecipeCard(
                    recipe: recommended[i],
                    onTap: () => _openDetail(context, recommended[i]),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {},
                      child: Row(
                        children: [
                          const Text('Breakfast', style: AppTextStyles.h2),
                          const SizedBox(width: 4),
                          const Icon(Icons.chevron_right,
                              size: 20, color: AppColors.textPrimary),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${breakfast.length} recipes',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.24,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: breakfast.length,
                  itemBuilder: (_, i) => SmallRecipeCard(
                    recipe: breakfast[i],
                    onTap: () => _openDetail(context, breakfast[i]),
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }
}
