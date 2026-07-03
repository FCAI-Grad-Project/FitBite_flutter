import 'package:flutter/material.dart';
import '../../Log/models/food_item.dart';
import '../../Log/services/log_service.dart';
import '../services/scan_service.dart';

const _kGreen = Color(0xFF78B13F);
const _kUnitLabels = {
  'g': 'Grams',
  'ml': 'Milliliters',
  'oz': 'Ounces',
  'cup': 'Cup',
  'tbsp': 'Tablespoon',
  'tsp': 'Teaspoon',
  'piece': 'Piece',
};

enum _LookupState { loading, found, notFound, error }

class BarcodeScanResultScreen extends StatefulWidget {
  final String barcode;
  const BarcodeScanResultScreen({super.key, required this.barcode});

  @override
  State<BarcodeScanResultScreen> createState() => _BarcodeScanResultScreenState();
}

class _BarcodeScanResultScreenState extends State<BarcodeScanResultScreen> {
  final _service = ScanService();
  final _logService = LogService();

  _LookupState _state = _LookupState.loading;
  String? _errorMsg;
  FoodItem? _item;
  double _grams = 100;
  String _unit = 'g';
  bool _isLogging = false;
  final _gramsCtrl = TextEditingController(text: '100');

  @override
  void initState() {
    super.initState();
    _lookup();
  }

  @override
  void dispose() {
    _gramsCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookup() async {
    setState(() => _state = _LookupState.loading);
    try {
      final item = await _service.lookupBarcode(widget.barcode);
      if (!mounted) return;
      setState(() {
        _item = item;
        _grams = item?.quantity ?? 100;
        _unit = item?.unit ?? 'g';
        _gramsCtrl.text = _grams.toInt().toString();
        _state = item == null ? _LookupState.notFound : _LookupState.found;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _LookupState.error;
        _errorMsg = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  void _showMealTypePicker() {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                  color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
            ),
            const Text('Log to Meal',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
            const SizedBox(height: 4),
            const Text('Choose the meal for this product',
                style: TextStyle(fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 8),
            ...[
              ('Breakfast', 'BREAKFAST', Icons.wb_sunny_rounded, Color(0xFFFF8C42)),
              ('Lunch', 'LUNCH', Icons.restaurant_rounded, Color(0xFF2DC5A2)),
              ('Dinner', 'DINNER', Icons.nights_stay_rounded, Color(0xFF7E57C2)),
              ('Snack', 'SNACK', Icons.cookie_outlined, Color(0xFFEC407A)),
            ].map((opt) {
              final (label, type, icon, color) = opt;
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(vertical: 4),
                leading: Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
                  child: Icon(icon, color: color, size: 20),
                ),
                title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                onTap: () {
                  Navigator.pop(ctx);
                  _logItem(type);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  Future<void> _logItem(String mealType) async {
    final item = _item;
    if (item == null || _isLogging) return;
    setState(() => _isLogging = true);
    try {
      await _logService.logIngredient(
        date: DateTime.now(),
        ingredientId: item.id,
        quantity: _grams,
        unit: _unit,
        mealType: mealType,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${item.name} logged successfully!'),
        backgroundColor: _kGreen,
        behavior: SnackBarBehavior.floating,
      ));
      Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLogging = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString().replaceAll('Exception: ', '')),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  void _adjustGrams(double delta) {
    final next = (_grams + delta).clamp(1.0, 9999.0);
    setState(() {
      _grams = next;
      _gramsCtrl.text = next.toInt().toString();
    });
  }

  void _onGramsText(String v) {
    final parsed = double.tryParse(v);
    if (parsed != null && parsed > 0) setState(() => _grams = parsed);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: const Color(0xFF1B1B1B),
        title: const Text('Barcode result', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F7F7),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFEEEEEE)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.qr_code_2_rounded, color: Color(0xFF1B1B1B), size: 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(widget.barcode, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(child: SingleChildScrollView(child: _stateBody())),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _state == _LookupState.found && !_isLogging ? _showMealTypePicker : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kGreen,
                  disabledBackgroundColor: const Color(0xFFE0E0E0),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _isLogging
                    ? const SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Add to log', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stateBody() {
    switch (_state) {
      case _LookupState.loading:
        return _infoRow(
          spinner: true,
          text: 'Looking up product…',
        );
      case _LookupState.notFound:
        return _infoCard(
          icon: Icons.search_off_rounded,
          color: Colors.orange,
          title: 'Product not found',
          subtitle: "We couldn't find a product for this barcode in our database.",
        );
      case _LookupState.error:
        return _infoCard(
          icon: Icons.wifi_off_rounded,
          color: Colors.red,
          title: 'Lookup failed',
          subtitle: _errorMsg ?? 'Something went wrong. Please try again.',
          extra: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TextButton.icon(
              onPressed: _lookup,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Retry'),
              style: TextButton.styleFrom(foregroundColor: _kGreen),
            ),
          ),
        );
      case _LookupState.found:
        return _resultCard(_item!);
    }
  }

  Widget _infoRow({required bool spinner, required String text}) {
    return Row(
      children: [
        if (spinner)
          const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: _kGreen)),
        const SizedBox(width: 14),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1B1B1B))),
        ),
      ],
    );
  }

  Widget _infoCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    Widget? extra,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(subtitle, style: const TextStyle(fontSize: 13, color: Color(0xFF6B6B6B), height: 1.5)),
          if (extra != null) extra,
        ],
      ),
    );
  }

  Widget _resultCard(FoodItem item) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF3FFE4),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (item.emoji != null) ...[
                    Text(item.emoji!, style: const TextStyle(fontSize: 26)),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(item.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              if (item.brand != null) ...[
                const SizedBox(height: 2),
                Text(item.brand!, style: const TextStyle(fontSize: 13, color: Color(0xFF6B6B6B))),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text('Quantity', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1B1B1B))),
        const SizedBox(height: 10),
        Row(
          children: [
            _circleStepBtn(Icons.remove_rounded, () => _adjustGrams(-5)),
            const SizedBox(width: 14),
            Expanded(
              child: TextField(
                controller: _gramsCtrl,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                onChanged: _onGramsText,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                decoration: const InputDecoration(border: InputBorder.none, isDense: true),
              ),
            ),
            const SizedBox(width: 14),
            _circleStepBtn(Icons.add_rounded, () => _adjustGrams(5)),
            const SizedBox(width: 12),
            _unitPicker(),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            _statBox('Calories', item.scaledKcal(item.gramsFor(_grams, _unit) ?? _grams).toStringAsFixed(0), const Color(0xFFFF6B35)),
            const SizedBox(width: 12),
            _statBox('Protein', item.scaledProtein(item.gramsFor(_grams, _unit) ?? _grams).toStringAsFixed(1), const Color(0xFF4CAF50)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _statBox('Carbs', item.scaledCarbs(item.gramsFor(_grams, _unit) ?? _grams).toStringAsFixed(1), const Color(0xFFFF8F00)),
            const SizedBox(width: 12),
            _statBox('Fat', item.scaledFat(item.gramsFor(_grams, _unit) ?? _grams).toStringAsFixed(1), const Color(0xFF9C27B0)),
          ],
        ),
      ],
    );
  }

  Widget _circleStepBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: Color(0xFFF0F0F0), shape: BoxShape.circle),
        child: Icon(icon, size: 18, color: const Color(0xFF1B1B1B)),
      ),
    );
  }

  Widget _unitPicker() {
    return PopupMenuButton<String>(
      initialValue: _unit,
      onSelected: (v) => setState(() => _unit = v),
      color: Colors.white,
      elevation: 8,
      offset: const Offset(0, 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      itemBuilder: (context) => _kUnitLabels.entries.map((e) {
        final selected = e.key == _unit;
        return PopupMenuItem<String>(
          value: e.key,
          height: 40,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: selected ? _kGreen.withValues(alpha: 0.12) : null,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  e.value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: selected ? _kGreen : const Color(0xFF1B1B1B),
                  ),
                ),
                if (selected) const Icon(Icons.check_rounded, size: 18, color: _kGreen),
              ],
            ),
          ),
        );
      }).toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(color: const Color(0xFFF0F0F0), borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_kUnitLabels[_unit] ?? _unit, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1B1B1B))),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Color(0xFF1B1B1B)),
          ],
        ),
      ),
    );
  }

  Widget _statBox(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 22),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            RichText(
              text: TextSpan(children: [
                TextSpan(
                  text: value,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: color),
                ),
                TextSpan(
                  text: label == 'Calories' ? ' kcal' : ' g',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color),
                ),
              ]),
            ),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF888888), fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
