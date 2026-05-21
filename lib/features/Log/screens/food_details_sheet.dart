import 'package:flutter/material.dart';
import '../models/food_item.dart';
import '../services/favourite_service.dart';

class FoodDetailSheet extends StatefulWidget {
  final FoodItem item;
  final String mealName;
  final Color accentColor;
  final void Function(FoodItem item, double quantity) onSaveToMeal;
  final VoidCallback? onStarToggled;
  final VoidCallback? onRemoveFromLog;
  final bool showMealPicker;
  final Future<void> Function(FoodItem item, double quantity, String mealType)? onSaveWithMealType;

  const FoodDetailSheet({
    super.key, required this.item,
    required this.mealName,
    required this.onSaveToMeal,
    this.accentColor = const Color(0xFF2DC5A2),
    this.onStarToggled,
    this.onRemoveFromLog,
    this.showMealPicker = false,
    this.onSaveWithMealType,
  });

  static Future<void> show({
    required BuildContext context,
    required FoodItem item,
    required String mealName,
    required void Function(FoodItem item, double quantity) onSaveToMeal,
    Color accentColor = const Color(0xFF2DC5A2),
    VoidCallback? onStarToggled,
    VoidCallback? onRemoveFromLog,
    bool showMealPicker = false,
    Future<void> Function(FoodItem, double, String)? onSaveWithMealType,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FoodDetailSheet(
        item: item,
        mealName: mealName,
        onSaveToMeal: onSaveToMeal,
        accentColor: accentColor,
        onStarToggled: onStarToggled,
        onRemoveFromLog: onRemoveFromLog,
        showMealPicker: showMealPicker,
        onSaveWithMealType: onSaveWithMealType,
      ),
    );
  }

  @override
  State<FoodDetailSheet> createState() => _FoodDetailSheetState();
}

class _FoodDetailSheetState extends State<FoodDetailSheet> {
  late String _input;
  bool _isStarred = false;
  bool _starLoading = false;
  bool _saving = false;
  String? _selectedMealType;
  final _favService = FavouriteService();

  static const _mealOptions = [
    ('Breakfast', 'BREAKFAST'),
    ('Lunch',     'LUNCH'),
    ('Dinner',    'DINNER'),
    ('Snack',     'SNACK'),
  ];

  @override
  void initState() {
    super.initState();
    _isStarred = widget.item.isStarred;
    _input = widget.item.quantity.toString();
    _loadStarred();
  }

  Future<void> _loadStarred() async {
    try {
      final ids = await _favService.getIngredientFavouriteIds();
      if (mounted) {
        setState(() {
          _isStarred = ids.contains(widget.item.id);
          widget.item.isStarred = _isStarred;
        });
      }
    } catch (_) {}
  }

  double get _quantity => double.tryParse(_input) ?? 0.0;

  void _onKey(String key) {
    setState(() {
      if (key == '⌫') {
        if (_input.isNotEmpty) {
          _input = _input.substring(0, _input.length - 1);
          if (_input.isEmpty) _input = '0';
        }
      } else if (key == '.') {
        if (!_input.contains('.')) _input += '.';
      } else {
        if (_input == '0' || _input == '0.0') {
          _input = key;
        } else {
          if (_input.length < 6) _input += key;
        }
      }
    });
  }

  Future<void> _toggleStar() async {
    if (_starLoading) return;
    setState(() => _starLoading = true);
    try {
      final newState = await _favService.toggleIngredientFavourite(
        widget.item.id,
        currentlyFavourited: _isStarred,
      );
      if (mounted) {
        setState(() => _isStarred = newState);
        widget.item.isStarred = newState;
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _starLoading = false);
    }
    widget.onStarToggled?.call();
  }

  Future<void> _save() async {
    if (widget.onSaveWithMealType != null) {
      if (widget.showMealPicker && _selectedMealType == null) return;
      widget.item.quantity = _quantity;
      setState(() => _saving = true);
      try {
        await widget.onSaveWithMealType!(
          widget.item, _quantity, _selectedMealType ?? widget.mealName,
        );
        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (mounted) {
          setState(() => _saving = false);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
          ));
        }
      }
    } else {
      widget.item.isAdded = true;
      widget.item.quantity = _quantity;
      widget.onSaveToMeal(widget.item, _quantity);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final qty = _quantity;
    final kcal = widget.item.scaledKcal(qty);
    final carbs = widget.item.scaledCarbs(qty);
    final protein = widget.item.scaledProtein(qty);
    final fat = widget.item.scaledFat(qty);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFE0E0E0), borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text(widget.item.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
              _starLoading
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.red)),
                    )
                  : IconButton(
                      onPressed: _toggleStar,
                      icon: Icon(
                        _isStarred ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        color: _isStarred ? Colors.red : Colors.grey,
                      ),
                    ),
            ],
          ),
          const SizedBox(height: 14),
          _MacroRow(kcal: kcal, carbs: carbs, protein: protein, fat: fat),
          const SizedBox(height: 20),
          _QuantityDisplay(input: _input, accentColor: widget.accentColor, unit: widget.item.unit),
          const SizedBox(height: 20),
          _Keypad(onKey: _onKey),
          if (widget.showMealPicker) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                for (final meal in _mealOptions)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedMealType = meal.$2),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: _selectedMealType == meal.$2
                                ? widget.accentColor
                                : const Color(0xFFF0F0F0),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            meal.$1,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _selectedMealType == meal.$2
                                  ? Colors.white
                                  : Colors.grey[700],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: widget.accentColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: widget.accentColor.withValues(alpha: 0.6),
                disabledForegroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                elevation: 0,
              ),
              child: _saving
                  ? const SizedBox(
                      width: 22, height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(
                      widget.showMealPicker
                          ? (_selectedMealType != null
                              ? 'Save to ${_mealOptions.firstWhere((m) => m.$2 == _selectedMealType).$1}'
                              : 'Select a Meal First')
                          : 'Save to ${widget.mealName}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroRow extends StatelessWidget {
  final double kcal, carbs, protein, fat;
  const _MacroRow({required this.kcal, required this.carbs, required this.protein, required this.fat});
  @override
  Widget build(BuildContext context) {
    const kGreen = Color(0xFF66BB6A);
    const kPurple = Color(0xFF7E57C2);
    const kOrange = Color(0xFFFF8C42);
    const kYellow = Color(0xFFFFB300);

    return Row(children: [
      _MacroChip(label: 'Calorie', value: '${kcal.toStringAsFixed(0)}kcal', bgColor: kGreen.withValues(alpha: 0.12), textColor: kGreen),
      const SizedBox(width: 8),
      _MacroChip(label: 'Protein', value: '${protein.toStringAsFixed(1)}g', bgColor: kPurple.withValues(alpha: 0.12), textColor: kPurple),
      const SizedBox(width: 8),
      _MacroChip(label: 'Fat', value: '${fat.toStringAsFixed(1)}g', bgColor: kOrange.withValues(alpha: 0.12), textColor: kOrange),
      const SizedBox(width: 8),
      _MacroChip(label: 'Carb', value: '${carbs.toStringAsFixed(1)}g', bgColor: kYellow.withValues(alpha: 0.12), textColor: const Color(0xFF9A6E00)),
    ]);
  }
}

class _MacroChip extends StatelessWidget {
  final String label, value; final Color bgColor, textColor;
  const _MacroChip({required this.label, required this.value, required this.bgColor, required this.textColor});
  @override
  Widget build(BuildContext context) {
    return Expanded(child: Container(padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8), decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(10)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(fontSize: 11, color: textColor.withValues(alpha: 0.8), fontWeight: FontWeight.w500)),
      Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textColor)),
    ])));
  }
}

class _QuantityDisplay extends StatelessWidget {
  final String input;
  final Color accentColor;
  final String unit;
  const _QuantityDisplay({required this.input, required this.accentColor, required this.unit});
  @override
  Widget build(BuildContext context) {
    return Container(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14), decoration: BoxDecoration(border: Border.all(color: accentColor, width: 1.5), borderRadius: BorderRadius.circular(12)), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(input, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
      const SizedBox(width: 8),
      Text(unit.contains('ml') ? 'ml' : 'g', style: const TextStyle(fontSize: 18, color: Colors.grey)),
    ]));
  }
}

class _Keypad extends StatelessWidget {
  final ValueChanged<String> onKey;
  const _Keypad({required this.onKey});
  @override
  Widget build(BuildContext context) {
    final keys = [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9'], ['.', '0', '⌫']];
    return Column(children: keys.map((row) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: row.map((key) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: GestureDetector(onTap: () => onKey(key), child: Container(height: 54, decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(10)), alignment: Alignment.center, child: key == '⌫' ? const Icon(Icons.backspace_outlined) : Text(key, style: const TextStyle(fontSize: 20))))))).toList()))).toList());
  }
}
