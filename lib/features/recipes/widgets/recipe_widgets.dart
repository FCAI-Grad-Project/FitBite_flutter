import 'package:flutter/material.dart';
import '../models/recipe_model.dart';
import '../themes/recipe_theme.dart';

// ─── ATOMS ───────────────────────────────────────────────────────────────────

class KcalBadge extends StatelessWidget {
  final int kcal;
  const KcalBadge({super.key, required this.kcal});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.local_fire_department, color: Colors.white, size: 14),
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
  const MacroRow({super.key, required this.protein, required this.carbs, required this.fat});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _MacroChip(label: 'Protein', value: '${protein}g'),
        _Divider(),
        _MacroChip(label: 'Carbs', value: '${carbs}g'),
        _Divider(),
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

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 2,
    height: 28,
    margin: const EdgeInsets.symmetric(horizontal: 12),
    color: AppColors.divider.withOpacity(0.7),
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
      if (nutrition.fiber != null) _NutrItem(value: '${nutrition.fiber}g', label: 'Fiber'),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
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
                fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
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
  const InstructionStep({super.key, required this.number, required this.text});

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
              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: AppTextStyles.body)),
        ],
      ),
    );
  }
}

// ─── CARDS ───────────────────────────────────────────────────────────────────

class FeaturedRecipeCard extends StatelessWidget {
  final Recipe recipe;
  final VoidCallback? onTap;
  const FeaturedRecipeCard({super.key, required this.recipe, this.onTap});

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
            BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 12, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  child: Image.network(
                    recipe.imageUrl,
                    height: 170,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(height: 145, color: AppColors.divider),
                  ),
                ),
                if (recipe.highlightKcal != null)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: KcalBadge(kcal: recipe.highlightKcal!),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(recipe.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.h3),
                  const SizedBox(height: 8),
                  MacroRow(
                      protein: recipe.protein,
                      carbs: recipe.carbs,
                      fat: recipe.fat),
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
  final Recipe recipe;
  final VoidCallback? onTap;
  const SmallRecipeCard({super.key, required this.recipe, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 145,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 3)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: Image.network(
                recipe.imageUrl,
                height: 100,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(height: 100, color: AppColors.divider),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.access_time, size: 10, color: AppColors.textLight),
                      const SizedBox(width: 2),
                      Text('${recipe.prepTime} min', style: AppTextStyles.caption),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    recipe.title,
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
                      const Icon(Icons.local_fire_department, size: 10, color: AppColors.primary),
                      const SizedBox(width: 2),
                      Text(
                        '${recipe.calories} Cal',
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

class RecipeSearchBar extends StatelessWidget {
  const RecipeSearchBar({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      height: 36,
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Search recipes',
          hintStyle: const TextStyle(fontSize: 12, color: AppColors.textLight),
          prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textLight),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}
