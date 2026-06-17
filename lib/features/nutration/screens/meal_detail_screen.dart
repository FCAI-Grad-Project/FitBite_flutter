import 'package:flutter/material.dart';
import '../../Log/models/food_item.dart';
import '../../Log/services/log_service.dart';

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
  });

  double get kcal {
    final fromMacros = (baseProtein * 4 + baseCarbs * 4 + baseFat * 9) * portionMultiplier;
    return fromMacros > 0 ? fromMacros : baseCalories * portionMultiplier;
  }

  double get protein => baseProtein * portionMultiplier;
  double get carbs => baseCarbs * portionMultiplier;
  double get fat => baseFat * portionMultiplier;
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

  int get _totalKcal =>
      _items.fold(0, (s, f) => s + f.scaledKcal(f.quantity).toInt()) +
      _entries.fold(0, (s, e) => s + e.kcal.toInt());

  double get _totalProtein =>
      _items.fold(0.0, (s, f) => s + f.scaledProtein(f.quantity)) +
      _entries.fold(0.0, (s, e) => s + e.protein);

  double get _totalCarbs =>
      _items.fold(0.0, (s, f) => s + f.scaledCarbs(f.quantity)) +
      _entries.fold(0.0, (s, e) => s + e.carbs);

  double get _totalFat =>
      _items.fold(0.0, (s, f) => s + f.scaledFat(f.quantity)) +
      _entries.fold(0.0, (s, e) => s + e.fat);

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red, duration: const Duration(seconds: 2)),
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

  Future<void> _updateMealEntry(MealLogEntry entry, double newMultiplier) async {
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
        title: const Text('Remove item?', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Text('Remove "$name" from this meal?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF888888))),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              onConfirm();
            },
            child: const Text('Remove', style: TextStyle(color: Color(0xFFE53935), fontWeight: FontWeight.w700)),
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
          final kcal = item.scaledKcal(qty).round();
          final protein = item.scaledProtein(qty);
          final carbs = item.scaledCarbs(qty);
          final fat = item.scaledFat(qty);

          void adjust(double delta) =>
              setModal(() => qty = (qty + delta).clamp(1.0, 9999.0));

          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              top: 20, left: 20, right: 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sheetHandle(),
                const SizedBox(height: 16),
                Text(item.name,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
                const SizedBox(height: 4),
                Text('Per 100 ${item.unit}',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF888888))),
                const SizedBox(height: 18),
                _macroPreviewRow(kcal, protein, carbs, fat),
                const SizedBox(height: 22),
                const Text('Quantity',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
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
          final baseKcal = entry.baseProtein * 4 + entry.baseCarbs * 4 + entry.baseFat * 9;
          final kcal = baseKcal > 0
              ? (baseKcal * multiplier).round()
              : (entry.baseCalories * multiplier).round();
          final protein = entry.baseProtein * multiplier;
          final carbs = entry.baseCarbs * multiplier;
          final fat = entry.baseFat * multiplier;

          void adjust(double delta) =>
              setModal(() => multiplier = (multiplier + delta).clamp(0.25, 10.0));

          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              top: 20, left: 20, right: 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sheetHandle(),
                const SizedBox(height: 16),
                Text(entry.name,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
                const SizedBox(height: 4),
                const Text('Adjust portion size',
                    style: TextStyle(fontSize: 12, color: Color(0xFF888888))),
                const SizedBox(height: 18),
                _macroPreviewRow(kcal, protein, carbs, fat),
                const SizedBox(height: 22),
                const Text('Portions',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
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
          width: 40, height: 4,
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
          _macroChip('${protein.toStringAsFixed(1)}g', 'Protein', const Color(0xFF8BC53F)),
          _macroChip('${carbs.toStringAsFixed(1)}g', 'Carbs', const Color(0xFFFF8F00)),
          _macroChip('${fat.toStringAsFixed(1)}g', 'Fat', const Color(0xFF9C27B0)),
        ],
      ),
    );
  }

  Widget _macroChip(String value, String label, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF888888))),
      ],
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44, height: 44,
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
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A)),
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
          elevation: 0,
        ),
        child: const Text('Save', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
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
      backgroundColor: const Color(0xFFF5F7F5),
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
            fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A),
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
                    child: _buildNutritionFacts(proteinGoal, carbsGoal, fatGoal),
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
              child: Icon(Icons.restaurant, size: 80, color: widget.mealColor.withValues(alpha: 0.4)),
            ),
          ),
          // Subtle bottom gradient for depth
          Positioned(
            bottom: 0, left: 0, right: 0,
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
            bottom: 14, right: 14,
            child: Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.88),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.camera_alt_outlined, size: 19, color: const Color(0xFF8BC53F)),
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
                Expanded(child: _statCell('${_totalCarbs.toStringAsFixed(1)} g', 'Carbs')),
              ],
            ),
          ),
          Container(height: 1, color: divColor),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(child: _statCell('${_totalProtein.toStringAsFixed(1)} g', 'Protein')),
                Container(width: 1, color: divColor),
                Expanded(child: _statCell('${_totalFat.toStringAsFixed(1)} g', 'Fat')),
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
          Text(value,
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF8BC53F))),
          const SizedBox(height: 3),
          Text(label,
              style: const TextStyle(fontSize: 13, color: Color(0xFF555555))),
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
                    const Divider(height: 1, color: Color(0xFFF0F0F0), indent: 16, endIndent: 16),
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
                    const Divider(height: 1, color: Color(0xFFF0F0F0), indent: 16, endIndent: 16),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _ingredientRow(FoodItem item) {
    final kcal = item.scaledKcal(item.quantity).round();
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
                  Text(item.name,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
                  const SizedBox(height: 2),
                  Text('${item.quantity.round()} ${item.unit}',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF888888))),
                ],
              ),
            ),
            Text('$kcal kcal',
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () => _confirmDelete(() => _deleteIngredient(item), item.name),
              child: Container(
                width: 32, height: 32,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFEBEE), shape: BoxShape.circle,
                ),
                child: const Icon(Icons.delete_outline, size: 17, color: Color(0xFFE53935)),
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
                  Text(entry.name,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
                  const SizedBox(height: 2),
                  Text('×${entry.portionMultiplier.toStringAsFixed(2)} portion',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF888888))),
                ],
              ),
            ),
            Text('$kcal kcal',
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () => _confirmDelete(() => _deleteMealEntry(entry), entry.name),
              child: Container(
                width: 32, height: 32,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFEBEE), shape: BoxShape.circle,
                ),
                child: const Icon(Icons.delete_outline, size: 17, color: Color(0xFFE53935)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutritionFacts(double proteinGoal, double carbsGoal, double fatGoal) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Nutrition Facts',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8EDE8)),
          ),
          child: Column(
            children: [
              _nutritionRow('Calories', _totalKcal.toDouble(), widget.calGoal.toDouble(), 'kcal',
                  const Color(0xFF8BC53F)),
              const Divider(height: 1, color: Color(0xFFF0F0F0), indent: 16, endIndent: 16),
              _nutritionRow('Protein', _totalProtein, proteinGoal, 'g', const Color(0xFF8BC53F)),
              const Divider(height: 1, color: Color(0xFFF0F0F0), indent: 16, endIndent: 16),
              _nutritionRow('Carbs', _totalCarbs, carbsGoal, 'g', const Color(0xFFFF8F00)),
              const Divider(height: 1, color: Color(0xFFF0F0F0), indent: 16, endIndent: 16),
              _nutritionRow('Fat', _totalFat, fatGoal, 'g', const Color(0xFF9C27B0)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _nutritionRow(String label, double value, double goal, String unit, Color color) {
    final progress = goal > 0 ? (value / goal).clamp(0.0, 1.0) : 0.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF444444))),
              Text('${value.round()} / ${goal.round()} $unit',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF888888))),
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            elevation: 0,
          ),
          child: const Text('Add more', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}
