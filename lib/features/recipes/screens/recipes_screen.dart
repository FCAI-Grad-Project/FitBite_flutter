import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/recipe_cubit.dart';
import '../cubits/recipe_state.dart';
import '../models/recipe_model.dart';
import '../service/recipe_service.dart';
import '../themes/recipe_theme.dart';
import '../widgets/recipe_widgets.dart';
import 'recipe_detail_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';


class RecipesScreen extends StatelessWidget {
  const RecipesScreen({super.key});

  void _openDetail(BuildContext context, Meal meal) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RecipeDetailScreen(meal: meal)),
    );
  }

  Future<void> _openSearchPanel(BuildContext context) async {
    final cubit = context.read<MealsCubit>();
    final loaded = cubit.state;
    final current =
    loaded is MealsLoaded ? loaded.activeFilters : const MealSearchFilters();

    final result = await showMealSearchPanel(
      context,
      initialName: current.search,
      initialIngredients: current.ingredients,
      initialTags: current.tags,
      initialMinCoverage: current.minCoverage,
    );

    if (result != null) {
      cubit.search(
        name: result.name,
        ingredients: result.ingredients,
        tags: result.tags,
        minCoverage: result.minCoverage,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      // Plug your real base URL / auth token here.
      create: (_) => MealsCubit(
        service: MealsApiService(),
      )..loadMeals(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: BlocBuilder<MealsCubit, MealsState>(
            builder: (context, state) {
              if (state is MealsLoading || state is MealsInitial) {
                return const Center(child: CircularProgressIndicator());
              }
              if (state is MealsError) {
                return Center(child: Text('Error: ${state.message}'));
              }

              final loaded = state as MealsLoaded;
              final isSearchMode = !loaded.activeFilters.isEmpty;

              return CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  // ── Header: title + search icon (always visible) ──────
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Row(
                        children: [
                          const Text('Recipes', style: AppTextStyles.h1),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.search),
                            tooltip: 'search',
                            onPressed: () => _openSearchPanel(context),
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (isSearchMode)
                    ..._buildSearchModeSlivers(context, loaded)
                  else
                    ..._buildNormalModeSlivers(context, loaded),

                  const SliverToBoxAdapter(child: SizedBox(height: 100)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // ── Normal mode: Recommended (horizontal) + Meal type (horizontal) ─────

  List<Widget> _buildNormalModeSlivers(
      BuildContext context, MealsLoaded loaded) {
    return [
      // ── Recommended for you ─────────────────────────────────────────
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
                  if (loaded.recommendedMeta != null &&
                      loaded.recommendedMeta!.totalPages > 1)
                    Text(
                      ' page ${loaded.recommendedMeta!.page} from ${loaded.recommendedMeta!.totalPages}',
                      style: AppTextStyles.caption,
                    ),
                ],
              ),
              const SizedBox(height: 4),

            ],
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: SizedBox(
          height: 270,
          child: Stack(
            children: [
              ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: loaded.recommendedMeals.length,
                itemBuilder: (_, i) => FeaturedRecipeCard(
                  meal: loaded.recommendedMeals[i],
                  onTap: () =>
                      _openDetail(context, loaded.recommendedMeals[i]),
                ),
              ),
              if (loaded.isRecommendedLoading)
                Container(
                  color: Colors.black.withOpacity(0.05),
                  child: const Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        ),
      ),
      if (loaded.recommendedMeta != null &&
          loaded.recommendedMeta!.totalPages > 1)
        SliverToBoxAdapter(
          child: PaginationControls(
            currentPage: loaded.recommendedMeta!.page,
            totalPages: loaded.recommendedMeta!.totalPages,
            hasNext: loaded.recommendedMeta!.hasNext,
            hasPrev: loaded.recommendedMeta!.hasPrev,
            isLoading: loaded.isRecommendedLoading,
            onPageChange: (p) =>
                context.read<MealsCubit>().goToRecommendedPage(p),
          ),
        ),

      // ── Meal type section (Breakfast/Lunch/Dinner/Snack) ─────────────
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => context.read<MealsCubit>().nextMealType(),
                child: Row(
                  children: [
                    Text(loaded.currentType.label, style: AppTextStyles.h2),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right,
                        size: 20, color: AppColors.textPrimary),
                  ],
                ),
              ),
              const Spacer(),
              if (loaded.typeMeta != null)
                Text(
                  '${loaded.typeMeta!.total} recipes',
                  style: AppTextStyles.caption,
                ),
            ],
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.30,
          child: loaded.isTypeLoading
              ? const Center(child: CircularProgressIndicator())
              : loaded.typeMeals.isEmpty
              ? Center(
            child: Text(
              'No ${loaded.currentType.label.toLowerCase()} meals yet',
              style: AppTextStyles.caption,
            ),
          )
              : ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: loaded.typeMeals.length,
            itemBuilder: (_, i) => SmallRecipeCard(
              meal: loaded.typeMeals[i],
              onTap: () =>
                  _openDetail(context, loaded.typeMeals[i]),
            ),
          ),
        ),
      ),
      if (loaded.typeMeta != null && loaded.typeMeta!.totalPages > 1)
        SliverToBoxAdapter(
          child: PaginationControls(
            currentPage: loaded.typeMeta!.page,
            totalPages: loaded.typeMeta!.totalPages,
            hasNext: loaded.typeMeta!.hasNext,
            hasPrev: loaded.typeMeta!.hasPrev,
            isLoading: loaded.isTypeLoading,
            onPageChange: (p) => context.read<MealsCubit>().goToTypePage(p),
          ),
        ),
    ];
  }

  // ── Search mode: vertical results only, replaces everything above ──────

  List<Widget> _buildSearchModeSlivers(
      BuildContext context, MealsLoaded loaded) {
    final results = loaded.searchResults;
    final meta = loaded.searchMeta;

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Row(
            children: [
              Text(
                meta != null ? '${meta.total} result' : "search results",
                style: AppTextStyles.h2,
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => context.read<MealsCubit>().clearSearch(),
                icon: const Icon(Icons.close, size: 18),
                label: const Text('clear search'),
              ),
            ],
          ),
        ),
      ),

      if (loaded.isSearching && results.isEmpty)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 60),
            child: Center(child: CircularProgressIndicator()),
          ),
        )
      else if (results.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
            child: Column(
              children: [
                const Icon(Icons.search_off,
                    size: 48, color: AppColors.textSecondary),
                const SizedBox(height: 12),
                const Text(
                  'no results match',
                  style: AppTextStyles.caption,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => _openSearchPanel(context),
                  child: const Text('modfiy filter'),
                ),
              ],
            ),
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList.separated(
            itemCount: results.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => Opacity(
              opacity: loaded.isSearching ? 0.5 : 1,
              child: FeaturedRecipeCard(
                meal: results[i],
                onTap: () => _openDetail(context, results[i]),
              ),
            ),
          ),
        ),

      if (meta != null && meta.totalPages > 1)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: PaginationControls(
              currentPage: meta.page,
              totalPages: meta.totalPages,
              hasNext: meta.hasNext,
              hasPrev: meta.hasPrev,
              isLoading: loaded.isSearching,
              onPageChange: (p) =>
                  context.read<MealsCubit>().goToSearchPage(p),
            ),
          ),
        ),
    ];
  }
}
