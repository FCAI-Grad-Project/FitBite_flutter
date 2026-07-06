import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/api_constants.dart';
import '../../Log/models/food_item.dart';
import '../../Log/services/log_service.dart';
import '../../Log/services/ingredient_service.dart';
import '../../Log/services/meal_service.dart';
import '../../Log/screens/logFood.dart' as log_screen;
import '../../scan/screens/scan_food_screen.dart';
import '../models/nutrition_model.dart';
import 'date_picker_modal.dart';

class MealLogEntry {
  final String logId;
  final String mealId;
  final String mealType;
  final String name;
  final double baseCalories;
  final double baseProtein;
  final double baseCarbs;
  final double baseFat;
  double portionMultiplier;
  final double servingSize;
  final String servingUnit;
  String? imageUrl;

  MealLogEntry({
    required this.logId,
    required this.mealId,
    required this.mealType,
    required this.name,
    required this.baseCalories,
    required this.baseProtein,
    required this.baseCarbs,
    required this.baseFat,
    required this.portionMultiplier,
    this.servingSize = 0,
    this.servingUnit = 'g',
    this.imageUrl,
  });

  double get kcal {
    final fromMacros =
        (baseProtein * 4 + baseCarbs * 4 + baseFat * 9) * portionMultiplier;
    return fromMacros > 0 ? fromMacros : baseCalories * portionMultiplier;
  }

  double get protein => baseProtein * portionMultiplier;
  double get carbs => baseCarbs * portionMultiplier;
  double get fat => baseFat * portionMultiplier;

  bool get _isWeightServing =>
      servingUnit.toLowerCase().contains('g') &&
      !servingUnit.toLowerCase().contains('mg');
  bool get _isCountServing {
    final u = servingUnit.toLowerCase();
    return u.contains('pcs') || u.contains('piece') || u.contains('serving');
  }

  /// Whether the portion can be shown/edited as an absolute quantity
  /// (grams or pieces) instead of a raw ×multiplier.
  bool get hasQuantityServing =>
      servingSize > 0 && (_isWeightServing || _isCountServing);

  String get quantityUnitLabel => _isCountServing ? 'pcs' : 'g';

  double get quantity => servingSize * portionMultiplier;
}

class MealDetailScreen extends StatefulWidget {
  final String mealName;
  final String imagePath;
  final Color mealColor;
  final int calGoal;
  final DateTime date;
  final LogService logService;
  final List<FoodItem> ingredientItems;
  final List<MealLogEntry> mealEntries;
  final VoidCallback onAddMore;

  const MealDetailScreen({
    super.key,
    required this.mealName,
    required this.imagePath,
    required this.mealColor,
    required this.calGoal,
    required this.date,
    required this.logService,
    required this.ingredientItems,
    required this.mealEntries,
    required this.onAddMore,
  });

  @override
  State<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends State<MealDetailScreen> {
  late List<FoodItem> _items;
  late List<MealLogEntry> _entries;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _items = List<FoodItem>.from(widget.ingredientItems);
    _entries = List<MealLogEntry>.from(widget.mealEntries);
  }

  // scaledKcal/etc. treat their argument as grams — quantity alone is only
  // correct when unit == 'g', so every item goes through gramsFor first.
  int get _totalKcal =>
      _items.fold(
        0,
        (s, f) =>
            s +
            f.scaledKcal(f.gramsFor(f.quantity, f.unit) ?? f.quantity).toInt(),
      ) +
      _entries.fold(0, (s, e) => s + e.kcal.toInt());

  double get _totalProtein =>
      _items.fold(
        0.0,
        (s, f) =>
            s + f.scaledProtein(f.gramsFor(f.quantity, f.unit) ?? f.quantity),
      ) +
      _entries.fold(0.0, (s, e) => s + e.protein);

  double get _totalCarbs =>
      _items.fold(
        0.0,
        (s, f) =>
            s + f.scaledCarbs(f.gramsFor(f.quantity, f.unit) ?? f.quantity),
      ) +
      _entries.fold(0.0, (s, e) => s + e.carbs);

  double get _totalFat =>
      _items.fold(
        0.0,
        (s, f) => s + f.scaledFat(f.gramsFor(f.quantity, f.unit) ?? f.quantity),
      ) +
      _entries.fold(0.0, (s, e) => s + e.fat);

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _deleteIngredient(FoodItem item) async {
    if (item.logId == null) {
      setState(() => _items.remove(item));
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.logService.deleteLoggedIngredient(
        date: widget.date,
        logIngredientId: item.logId!,
      );
      setState(() => _items.remove(item));
    } catch (_) {
      _showError('Failed to remove item');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _updateIngredient(FoodItem item, double newQty) async {
    if (item.logId == null) {
      setState(() => item.quantity = newQty);
      return;
    }
    try {
      await widget.logService.updateLoggedIngredient(
        date: widget.date,
        logIngredientId: item.logId!,
        quantity: newQty,
        unit: item.unit,
      );
      setState(() => item.quantity = newQty);
    } catch (_) {
      _showError('Failed to update quantity');
    }
  }

  Future<void> _deleteMealEntry(MealLogEntry entry) async {
    if (entry.logId.isEmpty) {
      setState(() => _entries.remove(entry));
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.logService.deleteLoggedMeal(
        date: widget.date,
        logMealId: entry.logId,
      );
      setState(() => _entries.remove(entry));
    } catch (_) {
      _showError('Failed to remove item');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _updateMealEntry(
    MealLogEntry entry,
    double newMultiplier,
  ) async {
    if (entry.logId.isEmpty) {
      setState(() => entry.portionMultiplier = newMultiplier);
      return;
    }
    try {
      await widget.logService.updateLoggedMeal(
        date: widget.date,
        logMealId: entry.logId,
        mealType: entry.mealType,
        portionMultiplier: newMultiplier,
      );
      setState(() => entry.portionMultiplier = newMultiplier);
    } catch (_) {
      _showError('Failed to update quantity');
    }
  }

  void _confirmDelete(VoidCallback onConfirm, String name) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Remove item?',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: Text('Remove "$name" from this meal?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF888888)),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              onConfirm();
            },
            child: const Text(
              'Remove',
              style: TextStyle(
                color: Color(0xFFE53935),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showIngredientDetail(FoodItem item) {
    double qty = item.quantity;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final grams = item.gramsFor(qty, item.unit) ?? qty;
          final kcal = item.scaledKcal(grams).round();
          final protein = item.scaledProtein(grams);
          final carbs = item.scaledCarbs(grams);
          final fat = item.scaledFat(grams);

          void adjust(double delta) =>
              setModal(() => qty = (qty + delta).clamp(1.0, 9999.0));

          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              top: 20,
              left: 20,
              right: 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sheetHandle(),
                const SizedBox(height: 16),
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Per 100 ${item.unit}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF888888),
                  ),
                ),
                const SizedBox(height: 18),
                _macroPreviewRow(kcal, protein, carbs, fat),
                const SizedBox(height: 22),
                const Text(
                  'Quantity',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _stepBtn(Icons.remove, () => adjust(-10)),
                    const SizedBox(width: 20),
                    _qtyDisplay('${qty.round()} ${item.unit}'),
                    const SizedBox(width: 20),
                    _stepBtn(Icons.add, () => adjust(10)),
                  ],
                ),
                const SizedBox(height: 24),
                _saveBtn(() {
                  Navigator.pop(ctx);
                  _updateIngredient(item, qty);
                }),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showMealEntryDetail(MealLogEntry entry) {
    double multiplier = entry.portionMultiplier;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final baseKcal =
              entry.baseProtein * 4 + entry.baseCarbs * 4 + entry.baseFat * 9;
          final kcal = baseKcal > 0
              ? (baseKcal * multiplier).round()
              : (entry.baseCalories * multiplier).round();
          final protein = entry.baseProtein * multiplier;
          final carbs = entry.baseCarbs * multiplier;
          final fat = entry.baseFat * multiplier;

          void adjust(double delta) => setModal(
            () => multiplier = (multiplier + delta).clamp(0.25, 10.0),
          );

          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              top: 20,
              left: 20,
              right: 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sheetHandle(),
                const SizedBox(height: 16),
                Text(
                  entry.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Adjust portion size',
                  style: TextStyle(fontSize: 12, color: Color(0xFF888888)),
                ),
                const SizedBox(height: 18),
                _macroPreviewRow(kcal, protein, carbs, fat),
                const SizedBox(height: 22),
                const Text(
                  'Portions',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _stepBtn(Icons.remove, () => adjust(-0.25)),
                    const SizedBox(width: 20),
                    _qtyDisplay('×${multiplier.toStringAsFixed(2)}'),
                    const SizedBox(width: 20),
                    _stepBtn(Icons.add, () => adjust(0.25)),
                  ],
                ),
                const SizedBox(height: 24),
                _saveBtn(() {
                  Navigator.pop(ctx);
                  _updateMealEntry(entry, multiplier);
                }),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _sheetHandle() => Center(
    child: Container(
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: const Color(0xFFE0E0E0),
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );

  Widget _macroPreviewRow(int kcal, double protein, double carbs, double fat) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF3FFE4),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _macroChip('$kcal', 'kcal', const Color(0xFF8BC53F)),
          _macroChip(
            '${protein.toStringAsFixed(1)}g',
            'Protein',
            const Color(0xFF8BC53F),
          ),
          _macroChip(
            '${carbs.toStringAsFixed(1)}g',
            'Carbs',
            const Color(0xFFFF8F00),
          ),
          _macroChip(
            '${fat.toStringAsFixed(1)}g',
            'Fat',
            const Color(0xFF9C27B0),
          ),
        ],
      ),
    );
  }

  Widget _macroChip(String value, String label, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xFF888888)),
        ),
      ],
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFFF3FFE4),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF8BC53F), width: 1.5),
        ),
        child: Icon(icon, color: const Color(0xFF8BC53F), size: 22),
      ),
    );
  }

  Widget _qtyDisplay(String text) {
    return Container(
      width: 120,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF3FFE4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF8BC53F), width: 1.5),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: Color(0xFF1A1A1A),
        ),
      ),
    );
  }

  Widget _saveBtn(VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF8BC53F),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
          elevation: 0,
        ),
        child: const Text(
          'Save',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasItems = _items.isNotEmpty || _entries.isNotEmpty;
    final proteinGoal = widget.calGoal > 0 ? widget.calGoal * 0.30 / 4 : 0.0;
    final carbsGoal = widget.calGoal > 0 ? widget.calGoal * 0.45 / 4 : 0.0;
    final fatGoal = widget.calGoal > 0 ? widget.calGoal * 0.25 / 9 : 0.0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1A1A1A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.mealName,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1A1A1A),
          ),
        ),
      ),
      body: Column(
        children: [
          if (_busy)
            const LinearProgressIndicator(
              color: Color(0xFF8BC53F),
              backgroundColor: Color(0xFFE0F7F3),
            ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildImage(),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildStatsGrid(),
                  ),
                  if (hasItems) ...[
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _buildFoodList(),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildNutritionFacts(
                      proteinGoal,
                      carbsGoal,
                      fatGoal,
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          _buildAddMoreButton(),
        ],
      ),
    );
  }

  Widget _buildImage() {
    return SizedBox(
      width: double.infinity,
      height: 230,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            widget.imagePath,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              color: const Color(0xFFF3FFE4),
              child: Icon(
                Icons.restaurant,
                size: 80,
                color: widget.mealColor.withValues(alpha: 0.4),
              ),
            ),
          ),
          // Subtle bottom gradient for depth
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 70,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.18),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 14,
            right: 14,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.88),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.camera_alt_outlined,
                size: 19,
                color: const Color(0xFF8BC53F),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    const divColor = Color(0xFFCCEBAA);
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF3FFE4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: divColor),
      ),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(child: _statCell('$_totalKcal kcal', 'Calories')),
                Container(width: 1, color: divColor),
                Expanded(
                  child: _statCell(
                    '${_totalCarbs.toStringAsFixed(1)} g',
                    'Carbs',
                  ),
                ),
              ],
            ),
          ),
          Container(height: 1, color: divColor),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _statCell(
                    '${_totalProtein.toStringAsFixed(1)} g',
                    'Protein',
                  ),
                ),
                Container(width: 1, color: divColor),
                Expanded(
                  child: _statCell('${_totalFat.toStringAsFixed(1)} g', 'Fat'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCell(String value, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: Color(0xFF8BC53F),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: Color(0xFF555555)),
          ),
        ],
      ),
    );
  }

  Widget _buildFoodList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_items.isNotEmpty)
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE8EDE8)),
            ),
            child: Column(
              children: [
                for (int i = 0; i < _items.length; i++) ...[
                  _ingredientRow(_items[i]),
                  if (i < _items.length - 1)
                    const Divider(
                      height: 1,
                      color: Color(0xFFF0F0F0),
                      indent: 16,
                      endIndent: 16,
                    ),
                ],
              ],
            ),
          ),
        if (_entries.isNotEmpty) ...[
          if (_items.isNotEmpty) const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE8EDE8)),
            ),
            child: Column(
              children: [
                for (int i = 0; i < _entries.length; i++) ...[
                  _mealEntryRow(_entries[i]),
                  if (i < _entries.length - 1)
                    const Divider(
                      height: 1,
                      color: Color(0xFFF0F0F0),
                      indent: 16,
                      endIndent: 16,
                    ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _ingredientRow(FoodItem item) {
    final kcal = item
        .scaledKcal(item.gramsFor(item.quantity, item.unit) ?? item.quantity)
        .round();
    return InkWell(
      onTap: () => _showIngredientDetail(item),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.quantity.round()} ${item.unit}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF888888),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '$kcal kcal',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () =>
                  _confirmDelete(() => _deleteIngredient(item), item.name),
              child: Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFEBEE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_outline,
                  size: 17,
                  color: Color(0xFFE53935),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mealEntryRow(MealLogEntry entry) {
    final kcal = entry.kcal.round();
    return InkWell(
      onTap: () => _showMealEntryDetail(entry),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '×${entry.portionMultiplier.toStringAsFixed(2)} portion',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF888888),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '$kcal kcal',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () =>
                  _confirmDelete(() => _deleteMealEntry(entry), entry.name),
              child: Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFEBEE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_outline,
                  size: 17,
                  color: Color(0xFFE53935),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutritionFacts(
    double proteinGoal,
    double carbsGoal,
    double fatGoal,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Nutrition Facts',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8EDE8)),
          ),
          child: Column(
            children: [
              _nutritionRow(
                'Calories',
                _totalKcal.toDouble(),
                widget.calGoal.toDouble(),
                'kcal',
                const Color(0xFF8BC53F),
              ),
              const Divider(
                height: 1,
                color: Color(0xFFF0F0F0),
                indent: 16,
                endIndent: 16,
              ),
              _nutritionRow(
                'Protein',
                _totalProtein,
                proteinGoal,
                'g',
                const Color(0xFF8BC53F),
              ),
              const Divider(
                height: 1,
                color: Color(0xFFF0F0F0),
                indent: 16,
                endIndent: 16,
              ),
              _nutritionRow(
                'Carbs',
                _totalCarbs,
                carbsGoal,
                'g',
                const Color(0xFFFF8F00),
              ),
              const Divider(
                height: 1,
                color: Color(0xFFF0F0F0),
                indent: 16,
                endIndent: 16,
              ),
              _nutritionRow(
                'Fat',
                _totalFat,
                fatGoal,
                'g',
                const Color(0xFF9C27B0),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _nutritionRow(
    String label,
    double value,
    double goal,
    String unit,
    Color color,
  ) {
    final progress = goal > 0 ? (value / goal).clamp(0.0, 1.0) : 0.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF444444),
                ),
              ),
              Text(
                '${value.round()} / ${goal.round()} $unit',
                style: const TextStyle(fontSize: 12, color: Color(0xFF888888)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: const Color(0xFFEEEEEE),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddMoreButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      color: Colors.white,
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton(
          onPressed: widget.onAddMore,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF8BC53F),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            elevation: 0,
          ),
          child: const Text(
            'Add more',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

// ── Today's Meals Screen (tabbed) ────────────────────────────────────────────

class TodaysMealsScreen extends StatefulWidget {
  final DateTime date;
  final int calGoal;
  final MealType initialMeal;

  const TodaysMealsScreen({
    super.key,
    required this.date,
    required this.calGoal,
    required this.initialMeal,
  });

  @override
  State<TodaysMealsScreen> createState() => _TodaysMealsScreenState();
}

class _TodaysMealsScreenState extends State<TodaysMealsScreen>
    with SingleTickerProviderStateMixin {
  static const _green = Color(0xFF8BC53F);

  final _logService = LogService();
  late final TabController _tabController;

  late DateTime _date;
  bool _loading = false;
  bool _busy = false;

  final Map<MealType, bool> _collapsed = {
    MealType.breakfast: false,
    MealType.lunch: false,
    MealType.dinner: false,
    MealType.snacks: false,
  };

  static const _defaultMealImages = {
    MealType.breakfast: 'assets/images/meal_breakfast.png',
    MealType.lunch: 'assets/images/meal_lunch.png',
    MealType.dinner: 'assets/images/meal_dinner.png',
    MealType.snacks: 'assets/images/meal_snacks.svg',
  };

  final Map<MealType, String?> _customImagePaths = {
    MealType.breakfast: null,
    MealType.lunch: null,
    MealType.dinner: null,
    MealType.snacks: null,
  };

  final Map<MealType, List<FoodItem>> _ingredients = {
    MealType.breakfast: [],
    MealType.lunch: [],
    MealType.dinner: [],
    MealType.snacks: [],
  };

  final Map<MealType, List<MealLogEntry>> _mealEntries = {
    MealType.breakfast: [],
    MealType.lunch: [],
    MealType.dinner: [],
    MealType.snacks: [],
  };

  static const _mealDefs = [
    (MealType.breakfast, 'Breakfast', '🌅', Icons.wb_sunny_rounded),
    (MealType.lunch, 'Lunch', '☀️', Icons.restaurant_rounded),
    (MealType.dinner, 'Dinner', '🌙', Icons.nights_stay_rounded),
    (MealType.snacks, 'Snacks', '🍎', Icons.favorite_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _date = widget.date;
    final idx = _mealDefs
        .indexWhere((d) => d.$1 == widget.initialMeal)
        .clamp(0, 3);
    _tabController = TabController(length: 4, vsync: this, initialIndex: idx);
    _loadData();
    _loadCustomImages();
  }

  Future<void> _loadCustomImages() async {
    final prefs = await SharedPreferences.getInstance();
    final loaded = <MealType, String?>{
      for (final t in MealType.values)
        t: prefs.getString('meal_image_${_mealTypeStr(t)}'),
    };
    if (!mounted) return;
    setState(() => _customImagePaths.addAll(loaded));
  }

  Future<void> _pickMealImage(MealType type) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _ImageSourceSheet(canReset: _customImagePaths[type] != null),
    );
    if (choice == null || !mounted) return;

    if (choice == 'reset') {
      await _setMealImage(type, null);
      return;
    }

    final picked = await ImagePicker().pickImage(
      source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1000,
      maxHeight: 1000,
      imageQuality: 85,
    );
    if (picked == null) return;
    await _setMealImage(type, picked.path);
  }

  Future<void> _setMealImage(MealType type, String? path) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'meal_image_${_mealTypeStr(type)}';
    if (path == null) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, path);
    }
    if (!mounted) return;
    setState(() => _customImagePaths[type] = path);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  MealType _parseMealType(String s) {
    switch (s.toUpperCase()) {
      case 'LUNCH':
        return MealType.lunch;
      case 'DINNER':
        return MealType.dinner;
      case 'SNACK':
      case 'SNACKS':
        return MealType.snacks;
      default:
        return MealType.breakfast;
    }
  }

  String _mealTypeStr(MealType type) {
    switch (type) {
      case MealType.breakfast:
        return 'BREAKFAST';
      case MealType.lunch:
        return 'LUNCH';
      case MealType.dinner:
        return 'DINNER';
      case MealType.snacks:
        return 'SNACK';
    }
  }

  List<Map<String, dynamic>> _extractList(
    Map<String, dynamic> data,
    List<String> keys,
  ) {
    for (final k in keys) {
      final v = data[k];
      if (v is List) return v.cast<Map<String, dynamic>>();
    }
    return [];
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final log = await _logService.getLogByDate(_date);

      final newIng = {for (final t in MealType.values) t: <FoodItem>[]};
      final rawIng =
          log['ingredient_logs'] ??
          log['ingredientLogs'] ??
          log['log_ingredients'] ??
          log['ingredients'] ??
          log['history'];
      for (final entry in (rawIng is List ? rawIng : <dynamic>[])) {
        final e = entry as Map<String, dynamic>;
        final rawI = e['ingredient'];
        final ing = rawI is Map
            ? Map<String, dynamic>.from(rawI)
            : <String, dynamic>{};
        final logId = e['id']?.toString();
        final ingredientId =
            ing['id']?.toString() ??
            e['ingredient_id']?.toString() ??
            e['ingredientId']?.toString() ??
            '';
        var name = (ing['name'] ?? e['name'] ?? '') as String;
        var kcal100 =
            (ing['calories_per_100g'] ??
                    ing['caloriesPer100g'] ??
                    e['calories_per_100g'] ??
                    0)
                .toDouble();
        var carb100 =
            (ing['carbs_per_100g'] ??
                    ing['carbsPer100g'] ??
                    e['carbs_per_100g'] ??
                    0)
                .toDouble();
        var prot100 =
            (ing['protein_per_100g'] ??
                    ing['proteinPer100g'] ??
                    e['protein_per_100g'] ??
                    0)
                .toDouble();
        var fat100 =
            (ing['fat_per_100g'] ?? ing['fatPer100g'] ?? e['fat_per_100g'] ?? 0)
                .toDouble();
        final unit = (e['unit'] ?? 'g') as String;
        final qty = (e['quantity'] ?? 100).toDouble();
        final mt = _parseMealType(
          (e['type'] ?? e['meal_type'] ?? e['mealType'] ?? 'BREAKFAST')
              as String,
        );
        // The backend sometimes puts an emoji character (e.g. "🧀") in
        // image_url instead of a real link — only treat it as a network
        // image when it actually looks like one, else fall back to emoji.
        var rawImg =
            (ing['image_url'] ??
                    ing['photo_url'] ??
                    e['image_url'] ??
                    e['photo_url'])
                ?.toString();
        var emoji = ing['emoji']?.toString();
        var portions = <Portion>[];
        // The log listing never includes per-ingredient portions, so a unit
        // like "pcs" can't be converted to grams without fetching the full
        // ingredient — without it gramsFor() falls back to treating the raw
        // quantity as grams, undercounting anything not already in grams.
        if ((name.isEmpty || !massUnitToGrams.containsKey(unit)) &&
            ingredientId.isNotEmpty) {
          try {
            final f = await IngredientService().getIngredientById(ingredientId);
            name = f.name;
            kcal100 = f.kcalPer100;
            carb100 = f.carbsPer100;
            prot100 = f.proteinPer100;
            fat100 = f.fatPer100;
            rawImg ??= f.imageUrl;
            emoji ??= f.emoji;
            portions = f.portions;
          } catch (_) {}
        }
        final isNetworkUrl =
            rawImg != null &&
            (rawImg.startsWith('http://') || rawImg.startsWith('https://'));
        newIng[mt]!.add(
          FoodItem(
            id: ingredientId,
            name: name,
            kcalPer100: kcal100,
            carbsPer100: carb100,
            proteinPer100: prot100,
            fatPer100: fat100,
            unit: unit,
            quantity: qty,
            portions: portions,
            imageUrl: isNetworkUrl ? rawImg : null,
            emoji: emoji ?? (!isNetworkUrl ? rawImg : null),
            isAdded: true,
            logId: logId,
          ),
        );
      }

      final newEntries = {for (final t in MealType.values) t: <MealLogEntry>[]};
      final seen = <String>{};
      final mealService = MealService();
      for (final e in _extractList(log, ['meal_logs', 'meals'])) {
        final id = e['id']?.toString() ?? '';
        if (id.isNotEmpty && !seen.add(id)) continue;
        final meal = e['meal'] as Map<String, dynamic>? ?? {};
        final mt = _parseMealType(
          (e['type'] ?? e['meal_type'] ?? e['mealType'] ?? 'BREAKFAST')
              as String,
        );
        final mealId = meal['id']?.toString() ?? e['meal_id']?.toString() ?? '';
        String name = (meal['name'] ?? e['name'] ?? '') as String;
        double baseCalories =
            (meal['total_calories'] ??
                    meal['totalCalories'] ??
                    e['total_calories'] ??
                    e['calories'] ??
                    0)
                .toDouble();
        double baseProtein =
            (meal['protein_grams'] ??
                    meal['proteinGrams'] ??
                    e['protein_grams'] ??
                    0)
                .toDouble();
        double baseCarbs =
            (meal['carb_grams'] ?? meal['carbGrams'] ?? e['carb_grams'] ?? 0)
                .toDouble();
        double baseFat =
            (meal['fat_grams'] ?? meal['fatGrams'] ?? e['fat_grams'] ?? 0)
                .toDouble();
        String? imageUrl =
            (meal['image_url'] ??
                    meal['photo_url'] ??
                    e['image_url'] ??
                    e['photo_url'])
                as String?;
        double servingSize = (meal['serving_size'] ?? meal['servingSize'] ?? 0)
            .toDouble();
        String servingUnit =
            (meal['serving_unit'] ?? meal['servingUnit'] ?? 'g') as String;

        // API log response often omits meal macros — fetch full meal details if needed
        final computedKcal = baseProtein * 4 + baseCarbs * 4 + baseFat * 9;
        if (computedKcal == 0 && baseCalories == 0 && mealId.isNotEmpty) {
          try {
            final fullMeal = await mealService.getMealById(mealId);
            if (name.isEmpty) name = fullMeal.name;
            baseProtein = fullMeal.proteinGrams;
            baseCarbs = fullMeal.carbGrams;
            baseFat = fullMeal.fatGrams;
            baseCalories = fullMeal.totalCalories;
            imageUrl ??= fullMeal.photoUrl;
            servingSize = fullMeal.servingSize;
            servingUnit = fullMeal.servingUnit;
          } catch (_) {}
        }

        newEntries[mt]!.add(
          MealLogEntry(
            logId: id,
            mealId: mealId,
            name: name,
            baseCalories: baseCalories,
            baseProtein: baseProtein,
            baseCarbs: baseCarbs,
            baseFat: baseFat,
            imageUrl: imageUrl,
            mealType:
                (e['type'] ?? e['meal_type'] ?? e['mealType'] ?? 'BREAKFAST')
                    as String,
            portionMultiplier:
                (e['portion_multiplier'] ?? e['portionMultiplier'] ?? 1.0)
                    .toDouble(),
            servingSize: servingSize,
            servingUnit: servingUnit,
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        for (final t in MealType.values) {
          _ingredients[t] = newIng[t]!;
          _mealEntries[t] = newEntries[t]!;
        }
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Totals ─────────────────────────────────────────────────────────────────

  int _mealKcal(MealType t) =>
      _ingredients[t]!.fold(
        0,
        (s, f) =>
            s +
            f.scaledKcal(f.gramsFor(f.quantity, f.unit) ?? f.quantity).toInt(),
      ) +
      _mealEntries[t]!.fold(0, (s, e) => s + e.kcal.toInt());

  double _mealProtein(MealType t) =>
      _ingredients[t]!.fold(
        0.0,
        (s, f) =>
            s + f.scaledProtein(f.gramsFor(f.quantity, f.unit) ?? f.quantity),
      ) +
      _mealEntries[t]!.fold(0.0, (s, e) => s + e.protein);

  double _mealCarbs(MealType t) =>
      _ingredients[t]!.fold(
        0.0,
        (s, f) =>
            s + f.scaledCarbs(f.gramsFor(f.quantity, f.unit) ?? f.quantity),
      ) +
      _mealEntries[t]!.fold(0.0, (s, e) => s + e.carbs);

  double _mealFat(MealType t) =>
      _ingredients[t]!.fold(
        0.0,
        (s, f) => s + f.scaledFat(f.gramsFor(f.quantity, f.unit) ?? f.quantity),
      ) +
      _mealEntries[t]!.fold(0.0, (s, e) => s + e.fat);

  // ── Sync / CRUD ────────────────────────────────────────────────────────────

  void _syncLog(
    MealType type,
    List<FoodItem> oldItems,
    List<FoodItem> newItems,
  ) async {
    final oldIds = oldItems
        .where((i) => i.logId != null)
        .map((i) => i.id)
        .toSet();
    for (final item in newItems.where(
      (i) => i.logId == null && !oldIds.contains(i.id),
    )) {
      try {
        final res = await _logService.logIngredient(
          date: _date,
          ingredientId: item.id,
          quantity: item.quantity,
          unit: item.unit,
          mealType: _mealTypeStr(type),
        );
        item.logId = res['id']?.toString();
      } catch (_) {}
    }
    final newIds = newItems.map((i) => i.id).toSet();
    for (final old in oldItems.where(
      (i) => !newIds.contains(i.id) && i.logId != null,
    )) {
      try {
        await _logService.deleteLoggedIngredient(
          date: _date,
          logIngredientId: old.logId!,
        );
      } catch (_) {}
    }
  }

  void _navigateToAddFood(MealType type, String label, String emoji) {
    final old = List<FoodItem>.from(_ingredients[type]!);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => log_screen.FoodLogScreen(
          mealTitle: label,
          mealEmoji: emoji,
          logDate: _date,
          items: List.from(_ingredients[type]!),
          onScanCamera: _onScanFoodTap,
          onDone: (added, _) {
            setState(() => _ingredients[type] = added);
            _syncLog(type, old, added);
          },
        ),
      ),
    ).then((_) => _loadData());
  }

  Future<void> _onScanFoodTap() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScanFoodScreen()),
    );
    if (mounted) _loadData();
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _deleteIngredient(MealType type, FoodItem item) async {
    if (item.logId == null) {
      setState(() => _ingredients[type]!.remove(item));
      return;
    }
    setState(() => _busy = true);
    try {
      await _logService.deleteLoggedIngredient(
        date: _date,
        logIngredientId: item.logId!,
      );
      setState(() => _ingredients[type]!.remove(item));
    } catch (_) {
      _showError('Failed to remove item');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteMealEntry(MealType type, MealLogEntry entry) async {
    if (entry.logId.isEmpty) {
      setState(() => _mealEntries[type]!.remove(entry));
      return;
    }
    setState(() => _busy = true);
    try {
      await _logService.deleteLoggedMeal(date: _date, logMealId: entry.logId);
      setState(() => _mealEntries[type]!.remove(entry));
    } catch (_) {
      _showError('Failed to remove item');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _updateIngredient(FoodItem item, double qty) async {
    if (item.logId == null) {
      setState(() => item.quantity = qty);
      return;
    }
    try {
      await _logService.updateLoggedIngredient(
        date: _date,
        logIngredientId: item.logId!,
        quantity: qty,
        unit: item.unit,
      );
      setState(() => item.quantity = qty);
    } catch (_) {
      _showError('Failed to update quantity');
    }
  }

  Future<void> _updateMealEntry(MealLogEntry entry, double mult) async {
    if (entry.logId.isEmpty) {
      setState(() => entry.portionMultiplier = mult);
      return;
    }
    try {
      await _logService.updateLoggedMeal(
        date: _date,
        logMealId: entry.logId,
        mealType: entry.mealType,
        portionMultiplier: mult,
      );
      setState(() => entry.portionMultiplier = mult);
    } catch (_) {
      _showError('Failed to update quantity');
    }
  }

  void _confirmDelete(VoidCallback onConfirm, String name) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE0E0E0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBEE),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: Color(0xFFE53935),
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Remove Item',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '"$name"',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF888888),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'will be removed from this meal.',
              style: TextStyle(fontSize: 13, color: Color(0xFF888888)),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFDDDDDD)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF888888),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      onConfirm();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE53935),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Remove',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showIngredientDetail(FoodItem item) {
    double qty = item.quantity;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          void adjust(double d) =>
              setModal(() => qty = (qty + d).clamp(1.0, 9999.0));
          final grams = item.gramsFor(qty, item.unit) ?? qty;
          return _EditSheet(
            title: item.name,
            subtitle: 'Per 100 ${item.unit}',
            kcal: item.scaledKcal(grams).round(),
            protein: item.scaledProtein(grams),
            carbs: item.scaledCarbs(grams),
            fat: item.scaledFat(grams),
            quantityLabel: '${qty.round()} ${item.unit}',
            onDecrease: () => adjust(-10),
            onIncrease: () => adjust(10),
            onSave: () {
              Navigator.pop(ctx);
              _updateIngredient(item, qty);
            },
          );
        },
      ),
    );
  }

  void _showMealEntryDetail(MealLogEntry entry) {
    double mult = entry.portionMultiplier;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          void adjust(double d) =>
              setModal(() => mult = (mult + d).clamp(0.25, 10.0));
          final base =
              entry.baseProtein * 4 + entry.baseCarbs * 4 + entry.baseFat * 9;
          final kcal = base > 0
              ? (base * mult).round()
              : (entry.baseCalories * mult).round();
          final quantityLabel = entry.hasQuantityServing
              ? '${entry.quantity.toStringAsFixed(entry._isCountServing ? 1 : 0)} ${entry.quantityUnitLabel}'
              : '×${mult.toStringAsFixed(2)}';
          return _EditSheet(
            title: entry.name,
            subtitle: 'Adjust portion size',
            kcal: kcal,
            protein: entry.baseProtein * mult,
            carbs: entry.baseCarbs * mult,
            fat: entry.baseFat * mult,
            quantityLabel: quantityLabel,
            onDecrease: () => adjust(-0.25),
            onIncrease: () => adjust(0.25),
            onSave: () {
              Navigator.pop(ctx);
              _updateMealEntry(entry, mult);
            },
          );
        },
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  String _appBarTitle() {
    final now = DateTime.now();
    final isToday =
        _date.year == now.year &&
        _date.month == now.month &&
        _date.day == now.day;
    if (isToday) return "Today's Meals";
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return "${days[_date.weekday - 1]}'s Meals";
  }

  String _formatDate(DateTime d) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F4),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1A1A1A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _appBarTitle(),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1A1A1A),
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined, color: _green),
            onPressed: () => DatePickerModal.show(
              context,
              selectedDate: _date,
              onDateSelected: (picked) {
                setState(() => _date = picked);
                _loadData();
              },
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: const Color(0xFFEEEEEE)),
        ),
      ),
      body: Column(
        children: [
          // Date row
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 13,
                  color: _green,
                ),
                const SizedBox(width: 6),
                Text(
                  _formatDate(_date),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF444444),
                  ),
                ),
              ],
            ),
          ),
          // Tab bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: TabBar(
              controller: _tabController,
              dividerColor: Colors.transparent,
              indicator: BoxDecoration(
                color: _green,
                borderRadius: BorderRadius.circular(30),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              labelColor: Colors.white,
              unselectedLabelColor: const Color(0xFF888888),
              labelStyle: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
              overlayColor: WidgetStateProperty.all(Colors.transparent),
              splashFactory: NoSplash.splashFactory,
              padding: EdgeInsets.zero,
              tabs: _mealDefs.map((def) {
                final (_, label, _, icon) = def;
                return Tab(
                  height: 44,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 17),
                      const SizedBox(height: 2),
                      Text(label),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          if (_loading || _busy)
            LinearProgressIndicator(
              color: _busy ? Colors.red : _green,
              backgroundColor: _busy
                  ? const Color(0xFFFFEBEE)
                  : const Color(0xFFE0F7F3),
              minHeight: 2,
            ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: _mealDefs.map((def) {
                final (type, label, emoji, icon) = def;
                return _buildTab(type, label, emoji, icon);
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mealImageHeader(MealType type, String label, IconData icon) {
    final customPath = _customImagePaths[type];
    final defaultAsset = _defaultMealImages[type]!;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        width: double.infinity,
        height: 160,
        child: Stack(
          fit: StackFit.expand,
          children: [
            customPath != null
                ? Image.file(
                    File(customPath),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _defaultMealAsset(defaultAsset),
                  )
                : _defaultMealAsset(defaultAsset),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 72,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.55),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 14,
              bottom: 14,
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 16, color: _green),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: GestureDetector(
                onTap: () => _pickMealImage(type),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.edit_outlined,
                    size: 17,
                    color: _green,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _defaultMealAsset(String path) {
    if (path.endsWith('.svg')) {
      return Container(
        color: const Color(0xFFF3FFE4),
        child: SvgPicture.asset(path, fit: BoxFit.cover),
      );
    }
    return Image.asset(
      path,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(color: const Color(0xFFF3FFE4)),
    );
  }

  Widget _buildTab(MealType type, String label, String emoji, IconData icon) {
    final items = _ingredients[type]!;
    final entries = _mealEntries[type]!;
    final kcal = _mealKcal(type);
    final count = items.length + entries.length;
    final collapsed = _collapsed[type]!;

    return RefreshIndicator(
      onRefresh: _loadData,
      color: _green,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _mealImageHeader(type, label, icon),
            const SizedBox(height: 12),
            // Section header
            GestureDetector(
              onTap: () => setState(() => _collapsed[type] = !collapsed),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFEEEEEE)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF3FFE4),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 18),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                          if (count > 0)
                            Text(
                              '$count meal${count == 1 ? '' : 's'}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF888888),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (kcal > 0) ...[
                      Text(
                        '$kcal kcal',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _green,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Icon(
                      collapsed
                          ? Icons.keyboard_arrow_down
                          : Icons.keyboard_arrow_up,
                      color: const Color(0xFF888888),
                      size: 22,
                    ),
                  ],
                ),
              ),
            ),

            if (!collapsed) ...[
              const SizedBox(height: 10),

              // Food list
              if (items.isEmpty && entries.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFEEEEEE)),
                  ),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.restaurant_menu,
                          size: 40,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No items logged for $label',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF888888),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFEEEEEE)),
                  ),
                  child: Column(
                    children: [
                      ...List.generate(
                        items.length,
                        (i) => Column(
                          children: [
                            if (i > 0)
                              const Divider(
                                height: 1,
                                color: Color(0xFFF0F0F0),
                                indent: 16,
                                endIndent: 16,
                              ),
                            _ingredientRow(type, items[i]),
                          ],
                        ),
                      ),
                      ...List.generate(
                        entries.length,
                        (i) => Column(
                          children: [
                            if (items.isNotEmpty || i > 0)
                              const Divider(
                                height: 1,
                                color: Color(0xFFF0F0F0),
                                indent: 16,
                                endIndent: 16,
                              ),
                            _mealEntryRow(type, entries[i]),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 10),

              // Add Meal button (dashed border)
              GestureDetector(
                onTap: () => _navigateToAddFood(type, label, emoji),
                child: CustomPaint(
                  painter: _DashedBorderPainter(color: _green, radius: 16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add, color: _green, size: 20),
                        SizedBox(width: 6),
                        Text(
                          'Add Meal',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: _green,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Total card
              if (kcal > 0) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3FFE4),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFCCEBAA)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$label Total',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                          Text(
                            '$kcal kcal',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _green,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _totalMacro(
                            'Protein',
                            _mealProtein(type),
                            const Color(0xFF1A1A1A),
                          ),
                          const SizedBox(width: 28),
                          _totalMacro(
                            'Carbs',
                            _mealCarbs(type),
                            const Color(0xFFFF8F00),
                          ),
                          const SizedBox(width: 28),
                          _totalMacro(
                            'Fat',
                            _mealFat(type),
                            const Color(0xFF9C27B0),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _ingredientRow(MealType type, FoodItem item) {
    final grams = item.gramsFor(item.quantity, item.unit) ?? item.quantity;
    final kcal = item.scaledKcal(grams).round();
    final protein = item.scaledProtein(grams);
    final carbs = item.scaledCarbs(grams);
    final fat = item.scaledFat(grams);
    return Dismissible(
      key: ValueKey('ing_${item.logId ?? item.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        _confirmDelete(() => _deleteIngredient(type, item), item.name);
        return false;
      },
      background: _swipeDeleteBg(),
      child: InkWell(
        onTap: () => _showIngredientDetail(item),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              _thumbnail(
                Icons.restaurant,
                imageUrl: item.imageUrl,
                emoji: item.emoji,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$kcal kcal',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF888888),
                      ),
                    ),
                    const SizedBox(height: 4),
                    _macroTagRow(protein, carbs, fat),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: Color(0xFFCCCCCC),
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mealEntryRow(MealType type, MealLogEntry entry) {
    final kcal = entry.kcal.round();
    final protein = entry.protein;
    final carbs = entry.carbs;
    final fat = entry.fat;
    return Dismissible(
      key: ValueKey('meal_${entry.logId}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        _confirmDelete(() => _deleteMealEntry(type, entry), entry.name);
        return false;
      },
      background: _swipeDeleteBg(),
      child: InkWell(
        onTap: () => _showMealEntryDetail(entry),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              _thumbnail(Icons.set_meal, imageUrl: entry.imageUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$kcal kcal',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF888888),
                      ),
                    ),
                    const SizedBox(height: 4),
                    _macroTagRow(protein, carbs, fat),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: Color(0xFFCCCCCC),
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _swipeDeleteBg() => Container(
    alignment: Alignment.centerRight,
    padding: const EdgeInsets.only(right: 20),
    decoration: const BoxDecoration(color: Color(0xFFFFEBEE)),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.delete_outline, color: Color(0xFFE53935), size: 22),
        SizedBox(width: 6),
        Text(
          'Delete',
          style: TextStyle(
            color: Color(0xFFE53935),
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ],
    ),
  );

  Widget _thumbnail(IconData icon, {String? imageUrl, String? emoji}) =>
      Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: const Color(0xFFF3FFE4),
          borderRadius: BorderRadius.circular(10),
        ),
        clipBehavior: Clip.antiAlias,
        child: imageUrl != null && imageUrl.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: imageUrl,
                cacheKey: ApiConstants.imageCacheKey(imageUrl),
                fit: BoxFit.cover,
                placeholder: (ctx, url) => Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _green,
                    ),
                  ),
                ),
                errorWidget: (ctx, url, e) =>
                    Icon(icon, color: _green, size: 26),
              )
            : emoji != null && emoji.isNotEmpty
            ? Center(child: Text(emoji, style: const TextStyle(fontSize: 24)))
            : Icon(icon, color: _green, size: 26),
      );

  Widget _macroTagRow(double protein, double carbs, double fat) => Row(
    children: [
      _macroTag('P', protein, const Color(0xFF8BC53F)),
      const SizedBox(width: 12),
      _macroTag('C', carbs, const Color(0xFFFF8F00)),
      const SizedBox(width: 12),
      _macroTag('F', fat, const Color(0xFF9C27B0)),
    ],
  );

  Widget _macroTag(String label, double grams, Color color) => RichText(
    text: TextSpan(
      children: [
        TextSpan(
          text: label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        TextSpan(
          text: ' ${grams.round()}g',
          style: const TextStyle(fontSize: 11, color: Color(0xFF666666)),
        ),
      ],
    ),
  );

  Widget _totalMacro(String label, double grams, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 11, color: Color(0xFF888888)),
      ),
      const SizedBox(height: 2),
      Text(
        '${grams.round()}g',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    ],
  );
}

// ── Meal image source sheet ───────────────────────────────────────────────────

class _ImageSourceSheet extends StatelessWidget {
  final bool canReset;

  const _ImageSourceSheet({required this.canReset});

  static const _green = Color(0xFF8BC53F);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFE0E0E0),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Change Meal Photo',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 20),
          _option(
            context,
            Icons.camera_alt_outlined,
            'Take Photo',
            () => Navigator.pop(context, 'camera'),
          ),
          const SizedBox(height: 12),
          _option(
            context,
            Icons.image_outlined,
            'Choose from Gallery',
            () => Navigator.pop(context, 'gallery'),
          ),
          if (canReset) ...[
            const SizedBox(height: 12),
            _option(
              context,
              Icons.restart_alt_rounded,
              'Reset to Default',
              () => Navigator.pop(context, 'reset'),
              color: const Color(0xFFE53935),
            ),
          ],
        ],
      ),
    );
  }

  Widget _option(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap, {
    Color? color,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFFEEEEEE)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: Icon(icon, size: 20, color: color ?? _green),
        label: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: color ?? const Color(0xFF1A1A1A),
          ),
        ),
      ),
    );
  }
}

// ── Edit bottom sheet ─────────────────────────────────────────────────────────

class _EditSheet extends StatelessWidget {
  final String title, subtitle, quantityLabel;
  final int kcal;
  final double protein, carbs, fat;
  final VoidCallback onDecrease, onIncrease, onSave;

  const _EditSheet({
    required this.title,
    required this.subtitle,
    required this.quantityLabel,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.onDecrease,
    required this.onIncrease,
    required this.onSave,
  });

  static const _green = Color(0xFF8BC53F);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        top: 20,
        left: 20,
        right: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE0E0E0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 12, color: Color(0xFF888888)),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF3FFE4),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _chip('$kcal', 'kcal', _green),
                _chip('${protein.toStringAsFixed(1)}g', 'Protein', _green),
                _chip(
                  '${carbs.toStringAsFixed(1)}g',
                  'Carbs',
                  const Color(0xFFFF8F00),
                ),
                _chip(
                  '${fat.toStringAsFixed(1)}g',
                  'Fat',
                  const Color(0xFF9C27B0),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _stepBtn(Icons.remove, onDecrease),
              const SizedBox(width: 20),
              Container(
                width: 120,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3FFE4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _green, width: 1.5),
                ),
                child: Text(
                  quantityLabel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              _stepBtn(Icons.add, onIncrease),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: onSave,
              style: ElevatedButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Save',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _chip(String value, String label, Color color) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        value,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
      const SizedBox(height: 2),
      Text(
        label,
        style: const TextStyle(fontSize: 11, color: Color(0xFF888888)),
      ),
    ],
  );

  static Widget _stepBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xFFF3FFE4),
        shape: BoxShape.circle,
        border: Border.all(color: _green, width: 1.5),
      ),
      child: Icon(icon, color: _green, size: 22),
    ),
  );
}

// ── Dashed border painter ─────────────────────────────────────────────────────

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const dashLen = 6.0;
    const gapLen = 4.0;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, size.height),
          Radius.circular(radius),
        ),
      );

    final metrics = path.computeMetrics().first;
    double dist = 0;
    while (dist < metrics.length) {
      final end = math.min(dist + dashLen, metrics.length);
      canvas.drawPath(metrics.extractPath(dist, end), paint);
      dist += dashLen + gapLen;
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}
