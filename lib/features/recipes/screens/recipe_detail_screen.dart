import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/api_constants.dart';
import '../models/recipe_model.dart';
import '../themes/recipe_theme.dart';
import '../widgets/recipe_widgets.dart';
import '../../Log/services/log_service.dart';
import '../../Log/services/favourite_service.dart';
import '../../meal_plan/services/meal_plan_service.dart';

// ─── Screen ───────────────────────────────────────────────────────────────────

class RecipeDetailScreen extends StatefulWidget {
  final Meal meal;
  // When set, shows "Add to Meal Plan" button to replace a deleted slot
  final String? planId;
  final DateTime? planDate;
  final String? mealType;

  const RecipeDetailScreen({
    super.key,
    required this.meal,
    this.planId,
    this.planDate,
    this.mealType,
  });

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  bool _isFav = false;
  bool _favLoading = true;
  bool _addingToPlan = false;
  final _favService = FavouriteService();
  final _planService = MealPlanService();

  @override
  void initState() {
    super.initState();
    _loadFavStatus();
  }

  Future<void> _loadFavStatus() async {
    try {
      final ids = await _favService.getFavouriteMealIds();
      if (mounted) {
        setState(() {
          _isFav = ids.contains(widget.meal.id);
          _favLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _favLoading = false);
    }
  }

  Future<void> _addToPlan() async {
    if (_addingToPlan || widget.planId == null || widget.planDate == null || widget.mealType == null) return;
    setState(() => _addingToPlan = true);
    try {
      await _planService.addMealEntry(
        planId: widget.planId!,
        mealId: widget.meal.id,
        plannedDate: widget.planDate!,
        mealType: widget.mealType!,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Meal added to plan!'),
          backgroundColor: Color(0xFF78B13F),
        ),
      );
      // Pop both detail and recipes screens back to meal plan
      int count = 0;
      Navigator.popUntil(context, (_) => count++ >= 2);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _addingToPlan = false);
    }
  }

  Future<void> _toggleFav() async {
    if (_favLoading) return;
    setState(() => _favLoading = true);
    try {
      final newState = await _favService.toggleFavourite(
        widget.meal.id,
        currentlyFavourited: _isFav,
      );
      if (mounted) setState(() { _isFav = newState; _favLoading = false; });
    } catch (e) {
      if (mounted) {
        setState(() => _favLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final meal = widget.meal;

    return Scaffold(
      backgroundColor: Colors.white,

      // ── White AppBar ──────────────────────────────────────────────────────
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        shadowColor: Colors.black12,
        centerTitle: true,
        title: const Text(
          'Recipe Info',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.background,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_back,
                color: AppColors.textPrimary, size: 20),
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.background,
              shape: BoxShape.circle,
            ),
            child: _favLoading
                ? const Padding(
                    padding: EdgeInsets.all(10),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.red),
                    ),
                  )
                : IconButton(
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      _isFav ? Icons.favorite : Icons.favorite_border,
                      color: _isFav ? Colors.red : Colors.grey.shade400,
                      size: 22,
                    ),
                    onPressed: _toggleFav,
                  ),
          ),
        ],
      ),

      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Hero image ────────────────────────────────────────────────
            CachedNetworkImage(
              imageUrl: meal.imageUrlSafe,
              cacheKey: ApiConstants.imageCacheKey(meal.imageUrlSafe),
              height: 240,
              width: double.infinity,
              fit: BoxFit.cover,
              errorWidget: (_, _, _) => Container(
                height: 240,
                color: const Color(0xFFCDD0D8),
                child: Center(
                  child: Icon(
                    Icons.restaurant,
                    color: Colors.white.withValues(alpha: 0.6),
                    size: 64,
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Title + kcal badge ────────────────────────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          meal.title,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            height: 1.25,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${meal.calories} kcal',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── Macros — 3 separate white cards ──────────────────
                  Row(
                    children: [
                      _MacroCard(value: '${meal.protein}g', label: 'Protein'),
                      const SizedBox(width: 10),
                      _MacroCard(value: '${meal.carbs}g', label: 'Carbs'),
                      const SizedBox(width: 10),
                      _MacroCard(value: '${meal.fat}g', label: 'Fat'),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // ── Meta chips ────────────────────────────────────────
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _MetaChip(
                          icon: Icons.access_time,
                          label: '${meal.prepTime} min'),
                      _MetaChip(
                          icon: Icons.restaurant_menu,
                          label: _capitalize(meal.type)),
                      if (meal.servingLabel.isNotEmpty)
                        _MetaChip(
                            icon: Icons.scale_outlined,
                            label: meal.servingLabel),
                      if (meal.tags.isNotEmpty)
                        _MetaChip(
                            icon: Icons.local_offer_outlined,
                            label: meal.tags.first),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // ── Ingredients ───────────────────────────────────────
                  if (meal.ingredientGroups.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Ingredients', style: AppTextStyles.h2),
                        Text(
                          '${meal.ingredients.length} items',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...meal.ingredientGroups
                        .expand((g) => g.items)
                        .map((item) => Padding(
                              padding: const EdgeInsets.only(bottom: 9),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(
                                        top: 5, right: 10),
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(item,
                                        style: AppTextStyles.body),
                                  ),
                                ],
                              ),
                            )),
                    const SizedBox(height: 24),
                  ],

                  // ── Cooking Instructions ──────────────────────────────
                  if (meal.instructions.isNotEmpty) ...[
                    const Text('Cooking Instructions',
                        style: AppTextStyles.h2),
                    const SizedBox(height: 12),
                    ...List.generate(
                      meal.instructions.length,
                      (i) => _BorderedStep(
                          number: i + 1, text: meal.instructions[i]),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // ── Notes / description ───────────────────────────────
                  if (meal.description != null &&
                      meal.description!.isNotEmpty) ...[
                    const Text('Notes', style: AppTextStyles.h2),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        meal.description!,
                        style: AppTextStyles.body
                            .copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                  ],

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ],
        ),
      ),

      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: widget.planId != null
              ? ElevatedButton.icon(
                  onPressed: _addingToPlan ? null : _addToPlan,
                  icon: _addingToPlan
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.playlist_add, color: Colors.white),
                  label: const Text(
                    'Add to Meal Plan',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF78B13F),
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                )
              : CustomGradientButton(
                  text: 'Add to Daily Log',
                  onTap: () => showAddToLogSheet(context, meal),
                ),
        ),
      ),
    );
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();
}

// ─── Macro card (white, rounded, shadow) ─────────────────────────────────────

class _MacroCard extends StatelessWidget {
  final String value;
  final String label;
  const _MacroCard({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.07),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Meta chip ────────────────────────────────────────────────────────────────

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Bordered instruction step ────────────────────────────────────────────────

class _BorderedStep extends StatelessWidget {
  final int number;
  final String text;
  const _BorderedStep({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '$number',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(text, style: AppTextStyles.body),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Add to Log bottom sheet ──────────────────────────────────────────────────

Future<void> showAddToLogSheet(BuildContext context, Meal meal) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _AddToLogSheet(meal: meal),
  );
}

class _AddToLogSheet extends StatefulWidget {
  final Meal meal;
  const _AddToLogSheet({required this.meal});

  @override
  State<_AddToLogSheet> createState() => _AddToLogSheetState();
}

class _AddToLogSheetState extends State<_AddToLogSheet> {
  String _selectedType = 'BREAKFAST';
  bool _isLoading = false;

  static const _mealTypes = [
    {'type': 'BREAKFAST', 'label': 'Breakfast', 'icon': Icons.wb_sunny_outlined},
    {'type': 'LUNCH',     'label': 'Lunch',     'icon': Icons.restaurant},
    {'type': 'DINNER',    'label': 'Dinner',    'icon': Icons.nights_stay_outlined},
    {'type': 'SNACK',     'label': 'Snack',     'icon': Icons.apple},
  ];

  Future<void> _add() async {
    setState(() => _isLoading = true);
    try {
      await LogService().logMeal(
        date: DateTime.now(),
        mealId: widget.meal.id,
        mealType: _selectedType,
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${widget.meal.title} added to $_selectedType!'),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('Failed: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const Text('Add to Daily Log', style: AppTextStyles.h2),
            const SizedBox(height: 4),
            Text(
              widget.meal.title,
              style: AppTextStyles.body
                  .copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            const Text(
              'Choose meal type:',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary),
            ),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 3.0,
              physics: const NeverScrollableScrollPhysics(),
              children: _mealTypes.map((t) {
                final isSelected = _selectedType == t['type'];
                return GestureDetector(
                  onTap: () =>
                      setState(() => _selectedType = t['type'] as String),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.divider,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          t['icon'] as IconData,
                          size: 17,
                          color: isSelected
                              ? Colors.white
                              : AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          t['label'] as String,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            CustomGradientButton(
              text: 'Add',
              onTap: _add,
              isLoading: _isLoading,
            ),
          ],
        ),
      ),
    );
  }
}
