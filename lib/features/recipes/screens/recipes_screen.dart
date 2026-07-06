import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/recipe_cubit.dart';
import '../cubits/recipe_state.dart';
import '../models/recipe_model.dart';
import '../service/recipe_service.dart';
import '../themes/recipe_theme.dart';
import '../widgets/recipe_widgets.dart';
import 'recipe_detail_screen.dart';
import '../../../core/widgets/custom_bottom_nav.dart';
import '../../../core/widgets/scan_menu_overlay.dart';
import '../../meal_plan/screens/meal_plan_screen.dart' deferred as meal_plan;
import '../../chat/screens/chat_screen.dart' deferred as chat_screen;
import '../../chat/cubits/chat_sessions_cubit.dart' deferred as chat_sessions;
import '../../chat/cubits/conversation_cubit.dart' deferred as chat_conv;

// ─── Entry point — provides the cubit ────────────────────────────────────────

class RecipesScreen extends StatelessWidget {
  final String? planId;
  final DateTime? planDate;
  final String? mealType;

  const RecipesScreen({super.key, this.planId, this.planDate, this.mealType});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => MealsCubit(service: MealsApiService())..loadMeals(),
      child: _RecipesBody(planId: planId, planDate: planDate, mealType: mealType),
    );
  }
}

// ─── Stateful body ────────────────────────────────────────────────────────────

class _RecipesBody extends StatefulWidget {
  final String? planId;
  final DateTime? planDate;
  final String? mealType;

  const _RecipesBody({this.planId, this.planDate, this.mealType});

  @override
  State<_RecipesBody> createState() => _RecipesBodyState();
}

class _RecipesBodyState extends State<_RecipesBody> with ScanMenuMixin {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    setState(() {});
    _debounce?.cancel();
    final text = _searchCtrl.text.trim();
    if (text.isEmpty) {
      context.read<MealsCubit>().clearSearch();
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) context.read<MealsCubit>().search(name: text);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  String _mealTypeLabel(String type) {
    switch (type.toUpperCase()) {
      case 'BREAKFAST': return 'Breakfast';
      case 'LUNCH':     return 'Lunch';
      case 'DINNER':    return 'Dinner';
      case 'SNACK':     return 'Snack';
      default:          return type;
    }
  }

  void _openDetail(BuildContext context, Meal meal) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RecipeDetailScreen(
          meal: meal,
          planId: widget.planId,
          planDate: widget.planDate,
          mealType: widget.mealType,
        ),
      ),
    );
  }

  Future<void> _handleNavTap(int index) async {
    if (index == 1) return; // already on recipes
    if (index == 0) {
      Navigator.popUntil(context, (route) => route.isFirst);
      return;
    }
    if (index == 2) {
      await meal_plan.loadLibrary();
      if (!mounted) return;
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => meal_plan.MealPlanScreen()));
      return;
    }
    if (index == 3) {
      await Future.wait([
        chat_screen.loadLibrary(),
        chat_sessions.loadLibrary(),
        chat_conv.loadLibrary(),
      ]);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => chat_sessions.ChatSessionsCubit()),
              BlocProvider(create: (_) => chat_conv.ConversationCubit()),
            ],
            child: chat_screen.ChatScreen(),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: CustomBottomNav(
        currentIndex: 1,
        onTap: _handleNavTap,
        onAddTap: toggleScanMenu,
        isMenuOpen: isScanMenuOpen,
      ),
      body: Stack(
        children: [
          SafeArea(
        child: BlocBuilder<MealsCubit, MealsState>(
          builder: (context, state) {
            if (state is MealsLoading || state is MealsInitial) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }
            if (state is MealsError) {
              return Center(child: Text('Error: ${state.message}'));
            }

            final loaded = state as MealsLoaded;
            final isSearchMode = !loaded.activeFilters.isEmpty;

            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // Title
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                    child: const Text('Recipes', style: AppTextStyles.h1),
                  ),
                ),

                // Pick-mode banner
                if (widget.planId != null)
                  SliverToBoxAdapter(
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3FFE4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFB5D98C)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.playlist_add, color: Color(0xFF78B13F), size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Choose a recipe to add as ${widget.mealType != null ? _mealTypeLabel(widget.mealType!) : "a meal"} replacement',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF3A6B1A),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Search bar
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildSearchBar(context),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 14)),

                // Filter chips
                SliverToBoxAdapter(
                  child: _FilterChips(
                    current: loaded.currentType,
                    onSelect: (t) =>
                        context.read<MealsCubit>().selectMealType(t),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 4)),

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
          Positioned.fill(child: buildScanMenuOverlay()),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    final hasText = _searchCtrl.text.isNotEmpty;

    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary, width: 1.0),
      ),
      child: TextField(
        controller: _searchCtrl,
        focusNode: _searchFocus,
        style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: 'Search recipes, meals...',
          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
          prefixIcon: const Icon(Icons.search_rounded,
              size: 20, color: AppColors.primary),
          suffixIcon: hasText
              ? GestureDetector(
                  onTap: () {
                    _searchCtrl.clear();
                    context.read<MealsCubit>().clearSearch();
                  },
                  child: const Icon(Icons.close,
                      size: 20, color: AppColors.textSecondary),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  // ── Normal mode ─────────────────────────────────────────────────────────────

  List<Widget> _buildNormalModeSlivers(
      BuildContext context, MealsLoaded loaded) {
    final typeTitle = loaded.currentType == MealTypeFilter.all
        ? 'All Meals'
        : loaded.currentType.label;

    return [
      const SliverToBoxAdapter(
        child: _SectionHeader(title: 'Featured Recipe'),
      ),
      SliverToBoxAdapter(
        child: loaded.isFeaturedLoading
            ? const _SectionPlaceholder(height: 220)
            : FeaturedSlider(
                meals: loaded.featuredMeals,
                onTap: (meal) => _openDetail(context, meal),
              ),
      ),

      const SliverToBoxAdapter(
        child: _SectionHeader(title: 'Recommended for You'),
      ),
      SliverToBoxAdapter(
        child: loaded.isRecommendedLoading
            ? const _SectionPlaceholder(height: 220)
            : loaded.recommendedMeals.isEmpty
                ? const _EmptySection(message: 'No recommendations yet')
                : SizedBox(
                    height: 220,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding:
                          const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: loaded.recommendedMeals.length,
                      itemBuilder: (_, i) => MealHorizontalCard(
                        meal: loaded.recommendedMeals[i],
                        onTap: () => _openDetail(
                            context, loaded.recommendedMeals[i]),
                      ),
                    ),
                  ),
      ),

      SliverToBoxAdapter(
        child: _TypeSectionHeader(title: typeTitle),
      ),
      SliverToBoxAdapter(
        child: loaded.isTypeLoading && loaded.typeMeals.isEmpty
            ? const _SectionPlaceholder(height: 220)
            : loaded.typeMeals.isEmpty
                ? _EmptySection(
                    message: 'No ${typeTitle.toLowerCase()} found')
                : SizedBox(
                    height: 220,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding:
                          const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: loaded.typeMeals.length +
                          (loaded.typeMeta != null &&
                                  loaded.typeMeta!.hasNext
                              ? 1
                              : 0),
                      itemBuilder: (_, i) {
                        if (i == loaded.typeMeals.length) {
                          return _SeeMoreCard(
                            isLoading: loaded.isTypeLoading,
                            onTap: () => context
                                .read<MealsCubit>()
                                .loadMoreTypeMeals(),
                          );
                        }
                        return MealHorizontalCard(
                          meal: loaded.typeMeals[i],
                          onTap: () =>
                              _openDetail(context, loaded.typeMeals[i]),
                        );
                      },
                    ),
                  ),
      ),
    ];
  }

  // ── Search mode ─────────────────────────────────────────────────────────────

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
                meta != null
                    ? '${meta.total} results'
                    : 'Search results',
                style: AppTextStyles.h2,
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () {
                  _searchCtrl.clear();
                  context.read<MealsCubit>().clearSearch();
                },
                icon: const Icon(Icons.close, size: 18),
                label: const Text('Clear'),
              ),
            ],
          ),
        ),
      ),
      if (loaded.isSearching && results.isEmpty)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 60),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
        )
      else if (results.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
                vertical: 60, horizontal: 24),
            child: Column(
              children: [
                const Icon(Icons.search_off,
                    size: 48, color: AppColors.textSecondary),
                const SizedBox(height: 12),
                const Text(
                  'No results match your search',
                  style: AppTextStyles.caption,
                  textAlign: TextAlign.center,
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
            separatorBuilder: (_, _) => const SizedBox(height: 12),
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

// ─── Local widgets ────────────────────────────────────────────────────────────

class _FilterChips extends StatelessWidget {
  final MealTypeFilter current;
  final void Function(MealTypeFilter) onSelect;

  const _FilterChips({required this.current, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: MealTypeFilter.values.map((t) {
          final selected = t == current;
          return GestureDetector(
            onTap: () => onSelect(t),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(
                  horizontal: 18, vertical: 9),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color:
                      selected ? AppColors.primary : AppColors.divider,
                ),
              ),
              child: Text(
                t.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? Colors.white
                      : AppColors.textSecondary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      child: Text(title, style: AppTextStyles.h2),
    );
  }
}

class _TypeSectionHeader extends StatelessWidget {
  final String title;
  const _TypeSectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      child: Text(title, style: AppTextStyles.h2),
    );
  }
}

class _SectionPlaceholder extends StatelessWidget {
  final double height;
  const _SectionPlaceholder({required this.height});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );
  }
}

class _EmptySection extends StatelessWidget {
  final String message;
  const _EmptySection({required this.message});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 80,
      child: Center(
        child: Text(message, style: AppTextStyles.caption),
      ),
    );
  }
}

class _SeeMoreCard extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onTap;

  const _SeeMoreCard({required this.isLoading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        width: 100,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(16),
          border:
              Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading)
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.primary,
                ),
              )
            else ...[
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_forward,
                    color: Colors.white, size: 18),
              ),
              const SizedBox(height: 10),
              const Text(
                'See More',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
