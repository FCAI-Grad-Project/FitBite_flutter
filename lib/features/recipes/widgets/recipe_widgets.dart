import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/api_constants.dart';
import '../models/recipe_model.dart';
import '../themes/recipe_theme.dart';

// ─── Search Panel ─────────────────────────────────────────────────────────────

class MealSearchPanelResult {
  final String? name;
  final List<String> ingredients;
  final List<String> tags;
  final double? minCoverage;

  const MealSearchPanelResult({
    this.name,
    required this.ingredients,
    required this.tags,
    this.minCoverage,
  });
}

Future<MealSearchPanelResult?> showMealSearchPanel(
  BuildContext context, {
  String? initialName,
  List<String> initialIngredients = const [],
  List<String> initialTags = const [],
  double? initialMinCoverage,
}) {
  return showModalBottomSheet<MealSearchPanelResult>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _MealSearchPanel(
      initialName: initialName,
      initialIngredients: initialIngredients,
      initialTags: initialTags,
      initialMinCoverage: initialMinCoverage,
    ),
  );
}

class _MealSearchPanel extends StatefulWidget {
  final String? initialName;
  final List<String> initialIngredients;
  final List<String> initialTags;
  final double? initialMinCoverage;

  const _MealSearchPanel({
    this.initialName,
    this.initialIngredients = const [],
    this.initialTags = const [],
    this.initialMinCoverage,
  });

  @override
  State<_MealSearchPanel> createState() => _MealSearchPanelState();
}

class _MealSearchPanelState extends State<_MealSearchPanel> {
  late final TextEditingController _nameController;
  late final TextEditingController _ingredientController;
  late List<String> _ingredients;
  late List<String> _selectedTags;

  bool _minCoverageEnabled = false;
  double _minCoverage = 0.5;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName ?? '');
    _ingredientController = TextEditingController();
    _ingredients = List.of(widget.initialIngredients);
    _selectedTags = List.of(widget.initialTags);
    if (widget.initialMinCoverage != null) {
      _minCoverageEnabled = true;
      _minCoverage = widget.initialMinCoverage!;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ingredientController.dispose();
    super.dispose();
  }

  void _addIngredientFromInput() {
    final parts = _ingredientController.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return;
    setState(() {
      for (final p in parts) {
        if (!_ingredients.contains(p)) _ingredients.add(p);
      }
      _ingredientController.clear();
    });
  }

  void _toggleTag(String tag) {
    setState(() {
      if (_selectedTags.contains(tag)) {
        _selectedTags.remove(tag);
      } else {
        _selectedTags.add(tag);
      }
    });
  }

  void _submit() {
    Navigator.of(context).pop(
      MealSearchPanelResult(
        name: _nameController.text.trim().isEmpty
            ? null
            : _nameController.text.trim(),
        ingredients: _ingredients,
        tags: _selectedTags,
        minCoverage: _minCoverageEnabled ? _minCoverage : null,
      ),
    );
  }

  void _clearAll() {
    setState(() {
      _nameController.clear();
      _ingredientController.clear();
      _ingredients = [];
      _selectedTags = [];
      _minCoverageEnabled = false;
      _minCoverage = 0.5;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (ctx, scrollController) {
          return SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Search',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    TextButton(
                        onPressed: _clearAll, child: const Text('Clear')),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Food name',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    hintText: 'e.g. chicken',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Ingredients',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextField(
                  controller: _ingredientController,
                  decoration: InputDecoration(
                    hintText: 'Add ingredients',
                    prefixIcon: const Icon(Icons.add),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onSubmitted: (_) => _addIngredientFromInput(),
                  textInputAction: TextInputAction.done,
                ),
                if (_ingredients.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _ingredients
                        .map((ing) => Chip(
                              label: Text(ing),
                              onDeleted: () =>
                                  setState(() => _ingredients.remove(ing)),
                            ))
                        .toList(),
                  ),
                ],
                const SizedBox(height: 20),
                const Text('Tags',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: kAvailableTags.map((tag) {
                    final selected = _selectedTags.contains(tag);
                    return FilterChip(
                      label: Text(tag),
                      selected: selected,
                      onSelected: (_) => _toggleTag(tag),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Min ingredient coverage',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    Switch(
                      value: _minCoverageEnabled,
                      onChanged: (v) =>
                          setState(() => _minCoverageEnabled = v),
                    ),
                  ],
                ),
                if (_minCoverageEnabled) ...[
                  Slider(
                    value: _minCoverage,
                    min: 0,
                    max: 1,
                    divisions: 20,
                    label: '${(_minCoverage * 100).round()}%',
                    onChanged: (v) => setState(() => _minCoverage = v),
                  ),
                  Text(
                    'Meals with at least ${(_minCoverage * 100).round()}% ingredient match',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _submit,
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Search'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

const List<String> kAvailableTags = [
  'vegan',
  'vegetarian',
  'high-protein',
  'low-carb',
  'low-fat',
  'gluten-free',
  'dairy-free',
  'keto',
  'quick',
];

// ─── Pagination ───────────────────────────────────────────────────────────────

class PaginationControls extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final bool hasNext;
  final bool hasPrev;
  final bool isLoading;
  final ValueChanged<int> onPageChange;

  const PaginationControls({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.hasNext,
    required this.hasPrev,
    required this.onPageChange,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          onPressed: (!isLoading && hasPrev)
              ? () => onPageChange(currentPage - 1)
              : null,
          icon: const Icon(Icons.chevron_left),
        ),
        if (isLoading)
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        else
          Text('Page $currentPage of $totalPages'),
        IconButton(
          onPressed: (!isLoading && hasNext)
              ? () => onPageChange(currentPage + 1)
              : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

// ─── Atoms ────────────────────────────────────────────────────────────────────

class KcalBadge extends StatelessWidget {
  final int kcal;
  const KcalBadge({super.key, required this.kcal});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.local_fire_department,
              color: Colors.white, size: 14),
          const SizedBox(width: 6),
          Text(
            '$kcal KCAL',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class MacroRow extends StatelessWidget {
  final int protein;
  final int carbs;
  final int fat;
  const MacroRow(
      {super.key,
      required this.protein,
      required this.carbs,
      required this.fat});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _MacroChip(label: 'Protein', value: '${protein}g'),
        _DividerLine(),
        _MacroChip(label: 'Carbs', value: '${carbs}g'),
        _DividerLine(),
        _MacroChip(label: 'Fat', value: '${fat}g'),
      ],
    );
  }
}

class _MacroChip extends StatelessWidget {
  final String label;
  final String value;
  const _MacroChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(label, style: AppTextStyles.caption),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DividerLine extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        width: 2,
        height: 28,
        margin: const EdgeInsets.symmetric(horizontal: 12),
        color: AppColors.divider.withValues(alpha: 0.7),
      );
}

class NutritionFactBox extends StatelessWidget {
  final NutritionInfo nutrition;
  const NutritionFactBox({super.key, required this.nutrition});

  @override
  Widget build(BuildContext context) {
    final items = [
      _NutrItem(value: '${nutrition.protein}g', label: 'Protein'),
      _NutrItem(value: '${nutrition.carbs}g', label: 'Carbs'),
      _NutrItem(value: '${nutrition.fat}g', label: 'Fat'),
      if (nutrition.fiber != null)
        _NutrItem(value: '${nutrition.fiber}g', label: 'Fiber'),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Nutrition Facts', style: AppTextStyles.h2),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: items.map((i) => _NutritionCell(item: i)).toList(),
          ),
        ],
      ),
    );
  }
}

class _NutrItem {
  final String value;
  final String label;
  const _NutrItem({required this.value, required this.label});
}

class _NutritionCell extends StatelessWidget {
  final _NutrItem item;
  const _NutritionCell({required this.item});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(item.value,
            style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary)),
        const SizedBox(height: 2),
        Text(item.label, style: AppTextStyles.caption),
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  const SectionTitle({super.key, required this.title});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(title, style: AppTextStyles.h2),
      );
}

class InstructionStep extends StatelessWidget {
  final int number;
  final String text;
  const InstructionStep(
      {super.key, required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '$number',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: AppTextStyles.body)),
        ],
      ),
    );
  }
}

// ─── Featured Slider (PageView with dot indicators) ───────────────────────────

class FeaturedSlider extends StatefulWidget {
  final List<Meal> meals;
  final void Function(Meal) onTap;

  const FeaturedSlider({super.key, required this.meals, required this.onTap});

  @override
  State<FeaturedSlider> createState() => _FeaturedSliderState();
}

class _FeaturedSliderState extends State<FeaturedSlider> {
  late final PageController _ctrl;
  Timer? _autoPlayTimer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = PageController(viewportFraction: 0.90);
    _startAutoPlay();
  }

  void _startAutoPlay() {
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || widget.meals.isEmpty) return;
      final next = (_page + 1) % widget.meals.length;
      _ctrl.animateToPage(
        next,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.meals.isEmpty) {
      return Container(
        height: 220,
        margin: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: AppColors.divider,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 220,
          child: PageView.builder(
            controller: _ctrl,
            itemCount: widget.meals.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) => FeaturedBigCard(
              meal: widget.meals[i],
              onTap: () => widget.onTap(widget.meals[i]),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            widget.meals.length,
            (i) => AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: _page == i ? 20 : 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: _page == i ? AppColors.primary : AppColors.divider,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Featured big card (used inside FeaturedSlider) ───────────────────────────

class FeaturedBigCard extends StatelessWidget {
  final Meal meal;
  final VoidCallback? onTap;

  const FeaturedBigCard({super.key, required this.meal, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: AppColors.divider,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(
                imageUrl: meal.imageUrlSafe,
                cacheKey: ApiConstants.imageCacheKey(meal.imageUrlSafe),
                fit: BoxFit.cover,
                errorWidget: (_, _, _) => Container(
                  color: const Color(0xFF2A2A3E),
                  child: Center(
                    child: Icon(Icons.restaurant,
                        color: Colors.white.withValues(alpha: 0.3), size: 48),
                  ),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.25, 1.0],
                    colors: [Colors.transparent, Color(0xDD000000)],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (meal.tags.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          meal.tags.first,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    const Spacer(),
                    Text(
                      meal.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(Icons.access_time,
                            color: Colors.white70, size: 13),
                        const SizedBox(width: 4),
                        Text(
                          meal.servingLabel.isNotEmpty
                              ? '${meal.prepTime} min • ${meal.servingLabel}'
                              : '${meal.prepTime} min',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.local_fire_department,
                                  color: Color(0xFFFF8C42), size: 13),
                              const SizedBox(width: 4),
                              Text(
                                '${meal.calories} kcal',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Horizontal meal card (Recommended & type sections) ───────────────────────

class MealHorizontalCard extends StatelessWidget {
  final Meal meal;
  final VoidCallback? onTap;

  const MealHorizontalCard({super.key, required this.meal, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 162,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              child: CachedNetworkImage(
                imageUrl: meal.imageUrlSafe,
                cacheKey: ApiConstants.imageCacheKey(meal.imageUrlSafe),
                height: 112,
                width: double.infinity,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) => Container(
                  height: 112,
                  color: const Color(0xFFCDD0D8),
                  child: Center(
                    child: Icon(Icons.restaurant,
                        color: Colors.white.withValues(alpha: 0.7), size: 36),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.access_time,
                          size: 11, color: AppColors.textSecondary),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          meal.servingLabel.isNotEmpty
                              ? '${meal.prepTime} mins • ${meal.servingLabel}'
                              : '${meal.prepTime} mins',
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    meal.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.local_fire_department,
                          size: 12, color: AppColors.primary),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          '${meal.calories} Calories',
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Legacy cards (still used by detail screen & search results) ──────────────

class FeaturedRecipeCard extends StatelessWidget {
  final Meal meal;
  final VoidCallback? onTap;
  const FeaturedRecipeCard({super.key, required this.meal, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 280,
        margin: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.07),
                blurRadius: 12,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(20)),
                  child: CachedNetworkImage(
                    imageUrl: meal.imageUrlSafe,
                    cacheKey: ApiConstants.imageCacheKey(meal.imageUrlSafe),
                    height: 170,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) =>
                        Container(height: 145, color: AppColors.divider),
                  ),
                ),
                if (meal.highlightKcal != null)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: KcalBadge(kcal: meal.highlightKcal!),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(meal.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.h3),
                  const SizedBox(height: 8),
                  MacroRow(
                      protein: meal.protein,
                      carbs: meal.carbs,
                      fat: meal.fat),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SmallRecipeCard extends StatelessWidget {
  final Meal meal;
  final VoidCallback? onTap;
  const SmallRecipeCard({super.key, required this.meal, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 145,
        height: 200,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              child: CachedNetworkImage(
                imageUrl: meal.imageUrlSafe,
                cacheKey: ApiConstants.imageCacheKey(meal.imageUrlSafe),
                height: 100,
                width: double.infinity,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) =>
                    Container(height: 100, color: AppColors.divider),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.access_time,
                          size: 10, color: AppColors.textLight),
                      const SizedBox(width: 2),
                      Text('${meal.prepTime} min',
                          style: AppTextStyles.caption),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    meal.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.local_fire_department,
                          size: 10, color: AppColors.primary),
                      const SizedBox(width: 2),
                      Text(
                        '${meal.calories} Cal',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Buttons ─────────────────────────────────────────────────────────────────

class CustomGradientButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final bool isLoading;

  const CustomGradientButton({
    super.key,
    required this.text,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFB8F568), Color(0xFF72AA12)],
        ),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: isLoading ? null : onTap,
          child: Center(
            child: isLoading
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : Text(
                    text,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
