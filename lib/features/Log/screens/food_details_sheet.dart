import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/api_constants.dart';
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
    super.key,
    required this.item,
    required this.mealName,
    required this.onSaveToMeal,
    this.accentColor = const Color(0xFF8BC53F),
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
    Color accentColor = const Color(0xFF8BC53F),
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
  late double _quantity;
  late String _unit;
  bool _isStarred = false;
  bool _starLoading = false;
  bool _saving = false;
  String? _selectedMealType;
  final _favService = FavouriteService();
  final _qtyController = TextEditingController();

  static const _mealOptions = [
    ('Breakfast', 'BREAKFAST'),
    ('Lunch',     'LUNCH'),
    ('Dinner',    'DINNER'),
    ('Snack',     'SNACK'),
  ];

  static const kGreen   = Color(0xFF8BC53F);
  static const kBg      = Color(0xFFF5F7F5);
  static const kCardBg  = Color(0xFFEFF7E3);

  List<String> get _availableUnits => widget.item.availableUnits;

  @override
  void initState() {
    super.initState();
    _quantity = widget.item.quantity > 0 ? widget.item.quantity : 100;
    final itemUnit = widget.item.unit.contains('ml') ? 'ml' : 'g';
    _unit = _availableUnits.contains(itemUnit) ? itemUnit : _availableUnits.first;
    _qtyController.text = _formatQty(_quantity);
    _isStarred = widget.item.isStarred;
    _loadStarred();
  }

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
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

  void _onQtyChanged(String v) {
    final parsed = double.tryParse(v);
    if (parsed != null && parsed > 0) setState(() => _quantity = parsed);
  }

  // Whole numbers show without a decimal point ("2"), fractional amounts
  // (e.g. half an egg) keep it ("0.5"), so the field doesn't fight the user
  // by re-truncating what they just typed.
  String _formatQty(double q) =>
      q == q.roundToDouble() ? q.toInt().toString() : q.toString();

  Future<void> _save() async {
    if (widget.onSaveWithMealType != null) {
      if (widget.showMealPicker && _selectedMealType == null) return;
      widget.item.quantity = _quantity;
      widget.item.unit = _unit;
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
      widget.item.unit = _unit;
      widget.onSaveToMeal(widget.item, _quantity);
      Navigator.pop(context);
    }
  }

  String get _saveLabel {
    if (!widget.showMealPicker) return 'Save to ${widget.mealName}';
    if (_selectedMealType == null) return 'Select a Meal First';
    final name = _mealOptions.firstWhere((m) => m.$2 == _selectedMealType).$1;
    return 'Save to $name';
  }

  @override
  Widget build(BuildContext context) {
    final grams   = widget.item.gramsFor(_quantity, _unit) ?? _quantity;
    final kcal    = widget.item.scaledKcal(grams);
    final protein = widget.item.scaledProtein(grams);
    final fat     = widget.item.scaledFat(grams);
    final carbs   = widget.item.scaledCarbs(grams);

    return Container(
      // Same background as home screen
      decoration: const BoxDecoration(
        color: kBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Drag handle ──────────────────────────────────────────────────
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // ── Title row ────────────────────────────────────────────────────
            Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: Color(0xFF1A1A1A)),
                  ),
                ),
                const Expanded(
                  child: Text(
                    'Food Details',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A)),
                  ),
                ),
                // Fav button
                GestureDetector(
                  onTap: _toggleStar,
                  child: _starLoading
                      ? const SizedBox(
                          width: 36, height: 36,
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.grey),
                          ))
                      : Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: _isStarred ? Colors.red.shade50 : Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _isStarred ? Colors.red.shade200 : Colors.grey.shade200,
                            ),
                          ),
                          child: Icon(
                            _isStarred ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            color: _isStarred ? Colors.red : Colors.grey.shade400,
                            size: 18,
                          ),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Header card ──────────────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: kCardBg,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _FoodAvatar(item: widget.item),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.item.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${_formatQty(_quantity)} $_unit',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF888888),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        kcal.toInt().toString(),
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          color: kGreen,
                        ),
                      ),
                      const Text(
                        'kcal',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF888888),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Macro boxes ──────────────────────────────────────────────────
            Row(
              children: [
                _MacroBox(
                  label: 'PROTEIN',
                  value: protein.toStringAsFixed(1),
                  unit: 'g',
                  bg: const Color(0xFFEDE7F6),
                  textColor: const Color(0xFF7E57C2),
                ),
                const SizedBox(width: 10),
                _MacroBox(
                  label: 'FAT',
                  value: fat.toStringAsFixed(fat < 1 ? 1 : 0),
                  unit: 'g',
                  bg: const Color(0xFFFFF3E0),
                  textColor: const Color(0xFFFF8C42),
                ),
                const SizedBox(width: 10),
                _MacroBox(
                  label: 'CARBS',
                  value: carbs.toStringAsFixed(carbs < 1 ? 1 : 0),
                  unit: 'g',
                  bg: const Color(0xFFFFFDE7),
                  textColor: const Color(0xFFFFB300),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ── Serving size ─────────────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'SERVING SIZE',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: kGreen,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Adjust your portion',
                    style: TextStyle(fontSize: 12, color: Color(0xFF888888)),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      // Quantity input
                      Expanded(
                        child: Container(
                          height: 52,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F0F0),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: TextField(
                            controller: _qtyController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                              TextInputFormatter.withFunction((oldValue, newValue) {
                                if ('.'.allMatches(newValue.text).length > 1) return oldValue;
                                return newValue;
                              }),
                            ],
                            textAlign: TextAlign.center,
                            textAlignVertical: TextAlignVertical.center,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A1A1A),
                            ),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                            onChanged: _onQtyChanged,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Unit dropdown
                      PopupMenuButton<String>(
                        initialValue: _unit,
                        onSelected: (val) => setState(() => _unit = val),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 4,
                        constraints: const BoxConstraints(minWidth: 120),
                        itemBuilder: (ctx) => _availableUnits.map((u) {
                          final selected = u == _unit;
                          return PopupMenuItem<String>(
                            value: u,
                            height: 44,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  u,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: selected ? kGreen : const Color(0xFF1A1A1A),
                                  ),
                                ),
                                if (selected)
                                  const Icon(Icons.check_rounded, size: 16, color: kGreen),
                              ],
                            ),
                          );
                        }).toList(),
                        child: Container(
                          height: 52,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: kGreen.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _unit,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: kGreen,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: kGreen),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Full nutrition ───────────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'FULL NUTRITION',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: kGreen,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _NutritionBar(
                    icon: Icons.water_drop_rounded,
                    iconColor: const Color(0xFF7E57C2),
                    label: 'Protein',
                    value: protein,
                    valueLabel: '${protein.toStringAsFixed(1)}g',
                    barColor: const Color(0xFF7E57C2),
                    maxValue: 50,
                  ),
                  const SizedBox(height: 12),
                  _NutritionBar(
                    icon: Icons.local_fire_department_rounded,
                    iconColor: const Color(0xFFFF8C42),
                    label: 'Fat',
                    value: fat,
                    valueLabel: '${fat.toStringAsFixed(1)}g',
                    barColor: const Color(0xFFFF8C42),
                    maxValue: 30,
                  ),
                  const SizedBox(height: 12),
                  _NutritionBar(
                    icon: Icons.bakery_dining_rounded,
                    iconColor: const Color(0xFFFFB300),
                    label: 'Carbs',
                    value: carbs,
                    valueLabel: '${carbs.toStringAsFixed(1)}g',
                    barColor: const Color(0xFFFFB300),
                    maxValue: 100,
                  ),
                ],
              ),
            ),

            // ── Meal picker ──────────────────────────────────────────────────
            if (widget.showMealPicker) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    for (final meal in _mealOptions)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedMealType = meal.$2),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                color: _selectedMealType == meal.$2
                                    ? kGreen
                                    : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                meal.$1,
                                style: TextStyle(
                                  fontSize: 11,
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
              ),
            ],

            const SizedBox(height: 16),

            // ── Save button ──────────────────────────────────────────────────
            GestureDetector(
              onTap: _saving ? null : _save,
              child: Container(
                width: double.infinity,
                height: 54,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8BC53F), Color(0xFF5E8A1E)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF8BC53F).withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: _saving
                      ? const SizedBox(
                          width: 22, height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          _saveLabel,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Sub-widgets ────────────────────────────────────────────────────────────────

class _FoodAvatar extends StatelessWidget {
  final FoodItem item;
  const _FoodAvatar({required this.item});

  @override
  Widget build(BuildContext context) {
    if (item.imageUrl != null && item.imageUrl!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: CachedNetworkImage(
          imageUrl: item.imageUrl!,
          cacheKey: ApiConstants.imageCacheKey(item.imageUrl!),
          width: 60, height: 60,
          fit: BoxFit.cover,
          errorWidget: (context, url, error) => _placeholder(),
        ),
      );
    }
    if (item.emoji != null && item.emoji!.isNotEmpty) {
      return Container(
        width: 60, height: 60,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(child: Text(item.emoji!, style: const TextStyle(fontSize: 30))),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() => Container(
    width: 60, height: 60,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Center(
      child: Text(
        item.name.isNotEmpty ? item.name[0].toUpperCase() : '?',
        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: Color(0xFF8BC53F),
        ),
      ),
    ),
  );
}

class _MacroBox extends StatelessWidget {
  final String label, value, unit;
  final Color bg, textColor;
  const _MacroBox({
    required this.label,
    required this.value,
    required this.unit,
    required this.bg,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: textColor,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: textColor),
                ),
                TextSpan(
                  text: unit,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: textColor.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _NutritionBar extends StatelessWidget {
  final IconData icon;
  final Color iconColor, barColor;
  final String label, valueLabel;
  final double value, maxValue;

  const _NutritionBar({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.valueLabel,
    required this.barColor,
    required this.maxValue,
  });

  @override
  Widget build(BuildContext context) {
    final fraction = (value / maxValue).clamp(0.0, 1.0);
    return Row(
      children: [
        Icon(icon, size: 20, color: iconColor),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                  ),
                  Text(
                    valueLabel,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: barColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: fraction,
                  backgroundColor: barColor.withValues(alpha: 0.15),
                  valueColor: AlwaysStoppedAnimation<Color>(barColor),
                  minHeight: 6,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
