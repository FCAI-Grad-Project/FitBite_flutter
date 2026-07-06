import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../models/scan_result.dart';
import '../services/scan_service.dart';
import '../../Log/services/log_service.dart';
import '../../Log/services/ingredient_service.dart';

const _kGreen = Color(0xFF78B13F);
const _kBg = Color(0xFFF3FFE4);

enum _DetectionState { submitting, analyzing, completed, failed, timedOut }

// Mutable wrapper for a detected item so the user can edit its serving.
// For weight-based items [quantity] is grams; for count-based items
// (estimation_method == "count") it's the piece count, shown/logged as pcs.
class _EditableItem {
  static int _counter = 0;
  final int uid;
  final String name;
  final bool isCountBased;
  double quantity;
  final double confidence;
  final double originalQuantity;
  final double originalGramsEstimate;
  final double originalCalories;
  final double originalProteinG;
  final double originalCarbsG;
  final double originalFatG;
  final String? ingredientId;
  final String? mealId;
  final double? mealServingSize;
  final String? mealServingUnit;

  _EditableItem.fromDetection(DetectionItem d)
      : uid = _counter++,
        name = d.name,
        isCountBased = d.isCountBased,
        quantity = d.isCountBased
            ? (d.count > 0 ? d.count : 1)
            : (d.grams > 0 ? d.grams : 100),
        confidence = d.confidence,
        originalQuantity = d.isCountBased
            ? (d.count > 0 ? d.count : 1)
            : (d.grams > 0 ? d.grams : 100),
        originalGramsEstimate = d.grams > 0 ? d.grams : 100,
        originalCalories = d.calories,
        originalProteinG = d.proteinG,
        originalCarbsG = d.carbsG,
        originalFatG = d.fatG,
        ingredientId = d.ingredientId,
        mealId = d.mealId,
        mealServingSize = d.mealServingSize,
        mealServingUnit = d.mealServingUnit;

  double get _ratio => quantity / originalQuantity;
  double get calories => originalCalories * _ratio;
  double get proteinG => originalProteinG * _ratio;
  double get carbsG => originalCarbsG * _ratio;
  double get fatG => originalFatG * _ratio;
  // Weight estimate scaled with edits, used for aggregate "total weight"
  // display even when the item itself is logged/edited by piece count.
  double get effectiveGrams => originalGramsEstimate * _ratio;
}

class FoodScanResultScreen extends StatefulWidget {
  final File photo;
  const FoodScanResultScreen({super.key, required this.photo});

  @override
  State<FoodScanResultScreen> createState() => _FoodScanResultScreenState();
}

class _FoodScanResultScreenState extends State<FoodScanResultScreen> {
  final _service = ScanService();
  final _logService = LogService();
  final _ingredientService = IngredientService();

  _DetectionState _state = _DetectionState.submitting;
  String? _errorMsg;
  int _pollCount = 0;
  Timer? _pollTimer;
  List<_EditableItem> _items = [];
  bool _isLogging = false;

  static const _maxPolls = 30; // 30 × 2.5 s = 75 seconds

  // ── Progressive tips (append-only, never cycle) ───────────────────────────

  static const _kTips = [
    'Identifying food items in your photo...',
    'Estimating portion sizes and weights...',
    'Calculating total calorie content...',
    'Breaking down protein, carbs & fat...',
    'Cross-referencing our nutrition database...',
    'Verifying food categories and types...',
    'Checking ingredient compositions...',
    'Analyzing texture and color patterns...',
    'Matching against 10,000+ food items...',
    'Refining portion size estimates...',
    'Computing macro nutrient ratios...',
    'Validating calorie calculations...',
    'Applying dietary classification...',
    'Finalizing your nutritional analysis...',
    'Almost there, polishing the results...',
    'Preparing your nutrition summary...',
    'Double-checking all the values...',
    'Wrapping up the analysis...',
  ];

  final List<String> _shownTips = [];
  int _nextTipIndex = 0;
  Timer? _tipTimer;
  final ScrollController _tipScrollCtrl = ScrollController();
  static const _tipRowHeight = 34.0;

  void _startTipCycle() {
    _tipTimer?.cancel();
    _nextTipIndex = 0;
    if (_kTips.isNotEmpty && mounted) {
      setState(() => _shownTips..clear()..add(_kTips[_nextTipIndex++]));
      _scrollTipsToBottom();
    }
    _tipTimer = Timer.periodic(const Duration(milliseconds: 2500), (_) {
      if (!mounted) return;
      if (_nextTipIndex < _kTips.length) {
        setState(() => _shownTips.add(_kTips[_nextTipIndex++]));
        _scrollTipsToBottom();
      } else {
        _tipTimer?.cancel();
        _tipTimer = null;
      }
    });
  }

  void _stopTipCycle() {
    _tipTimer?.cancel();
    _tipTimer = null;
  }

  void _scrollTipsToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_tipScrollCtrl.hasClients) return;
      _tipScrollCtrl.animateTo(
        _tipScrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _submit();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _tipTimer?.cancel();
    _tipScrollCtrl.dispose();
    super.dispose();
  }

  // ── Detection flow ─────────────────────────────────────────────────────────

  Future<void> _submit() async {
    _stopTipCycle();
    setState(() {
      _state = _DetectionState.submitting;
      _items = [];
    });
    try {
      final id = await _service.submitDetection(widget.photo);
      if (!mounted) return;
      setState(() {
        _state = _DetectionState.analyzing;
        _pollCount = 0;
        _shownTips.clear();
        _nextTipIndex = 0;
      });
      _startTipCycle();
      _startPolling(id);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _DetectionState.failed;
        _errorMsg = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  void _startPolling(String id) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(milliseconds: 2500), (_) => _poll(id));
  }

  Future<void> _poll(String id) async {
    if (!mounted) { _pollTimer?.cancel(); return; }
    _pollCount++;
    if (_pollCount > _maxPolls) {
      _pollTimer?.cancel();
      _stopTipCycle();
      if (mounted) setState(() => _state = _DetectionState.timedOut);
      return;
    }
    try {
      final data = await _service.getDetection(id);
      if (!mounted) return;
      final status = data['status'] as String? ?? '';
      if (status == 'completed') {
        _pollTimer?.cancel();
        _stopTipCycle();
        final ml = data['ml_response'];
        if (ml is Map<String, dynamic>) {
          final result = FoodScanResult.fromMlResponse(
            ml,
            resolvedItems: data['items'] as List<dynamic>?,
          );
          setState(() {
            _items = result.items.map(_EditableItem.fromDetection).toList();
            _state = _DetectionState.completed;
          });
        } else {
          setState(() {
            _state = _DetectionState.failed;
            _errorMsg = 'No detection data returned.';
          });
        }
      } else if (status == 'failed') {
        _pollTimer?.cancel();
        _stopTipCycle();
        setState(() {
          _state = _DetectionState.failed;
          _errorMsg = data['error_msg'] as String? ?? 'Detection failed.';
        });
      }
      // "pending" / "processing" → keep polling
    } catch (_) {
      // network hiccup — keep polling
    }
  }

  // ── Meal type picker ──────────────────────────────────────────────────────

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
            const Text('Choose the meal for this food',
                style: TextStyle(fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 8),
            ...[
              ('Breakfast', 'BREAKFAST', Icons.wb_sunny_rounded,    Color(0xFFFF8C42)),
              ('Lunch',     'LUNCH',     Icons.restaurant_rounded,   Color(0xFF8BC53F)),
              ('Dinner',    'DINNER',    Icons.nights_stay_rounded,  Color(0xFF7E57C2)),
              ('Snack',     'SNACK',     Icons.cookie_outlined,      Color(0xFFEC407A)),
            ].map((opt) {
              final (label, type, icon, color) = opt;
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(vertical: 4),
                leading: Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                title: Text(label,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                onTap: () {
                  Navigator.pop(ctx);
                  _doLogFood(type);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  // ── Direct log all items ───────────────────────────────────────────────────

  Future<void> _doLogFood(String mealType) async {
    if (_items.isEmpty || _isLogging) return;
    setState(() => _isLogging = true);

    int logged = 0;
    int failed = 0;

    for (final item in List<_EditableItem>.from(_items)) {
      try {
        // Prefer the catalog match the server already resolved for this
        // detection (FoodDetectionKeyMapping) — it's guaranteed to be the
        // same food/nutrition data shown in the result card. Falling back to
        // a live name search here previously could match an unrelated
        // ingredient and log the wrong food with the wrong calories.
        if (item.ingredientId != null) {
          await _logService.logIngredient(
            date: DateTime.now(),
            ingredientId: item.ingredientId!,
            quantity: item.quantity,
            unit: item.isCountBased ? 'pcs' : 'g',
            mealType: mealType,
          );
          logged++;
        } else if (item.mealId != null) {
          final servingSize = item.mealServingSize;
          final unit = (item.mealServingUnit ?? '').toLowerCase();
          final isCountUnit = unit.contains('pcs') || unit.contains('piece') || unit.contains('serving');
          final isWeightUnit = unit.contains('g') && !unit.contains('mg');
          double multiplier = 1.0;
          if (servingSize != null && servingSize > 0) {
            if (item.isCountBased && isCountUnit) {
              multiplier = item.quantity / servingSize;
            } else if (isWeightUnit) {
              multiplier = item.effectiveGrams / servingSize;
            }
          }
          await _logService.logMeal(
            date: DateTime.now(),
            mealId: item.mealId!,
            mealType: mealType,
            portionMultiplier: multiplier,
          );
          logged++;
        } else {
          final matches = await _ingredientService.getIngredients(
            search: item.name,
            limit: 1,
          );
          if (matches.isNotEmpty) {
            await _logService.logIngredient(
              date: DateTime.now(),
              ingredientId: matches.first.id,
              quantity: item.quantity,
              unit: item.isCountBased ? 'pcs' : 'g',
              mealType: mealType,
            );
            logged++;
          } else {
            failed++;
          }
        }
      } catch (_) {
        failed++;
      }
    }

    if (!mounted) return;
    setState(() => _isLogging = false);

    if (logged > 0) {
      final msg = failed > 0
          ? '$logged item${logged > 1 ? 's' : ''} logged, $failed could not be matched.'
          : 'All items logged successfully!';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: _kGreen,
        behavior: SnackBarBehavior.floating,
      ));
      // Pop all the way back to home (past ScanFoodScreen too)
      Navigator.popUntil(context, (route) => route.isFirst);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Could not log items — no matches found in database.'),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: const Color(0xFF1B1B1B),
        title: const Text('Scan Result',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  _photoPreview(),
                  const SizedBox(height: 20),
                  _stateBody(),
                ],
              ),
            ),
          ),
          _bottomBar(),
        ],
      ),
    );
  }

  Widget _photoPreview() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AspectRatio(
        aspectRatio: 1,
        child: Image.file(widget.photo, fit: BoxFit.cover),
      ),
    );
  }

  Widget _stateBody() {
    switch (_state) {
      case _DetectionState.submitting:
        return _infoCard(
          icon: Icons.cloud_upload_outlined,
          color: const Color(0xFF4A90D9),
          title: 'Uploading photo…',
          subtitle: 'Sending your image to the server.',
          showSpinner: true,
        );
      case _DetectionState.analyzing:
        return _analyzingCard();
      case _DetectionState.completed:
        return _resultBody();
      case _DetectionState.failed:
        return _infoCard(
          icon: Icons.error_outline_rounded,
          color: Colors.red,
          title: 'Detection failed',
          subtitle: _errorMsg ?? 'Something went wrong. Please try again.',
        );
      case _DetectionState.timedOut:
        return _infoCard(
          icon: Icons.timer_off_outlined,
          color: Colors.orange,
          title: 'Taking too long',
          subtitle: 'The server is busy. Please try again in a moment.',
        );
    }
  }

  // ── Analyzing card with rotating tips ──────────────────────────────────────

  Widget _analyzingCard() {
    final pct = (_pollCount / _maxPolls).clamp(0.0, 1.0);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _kGreen.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kGreen.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: _kGreen),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Analyzing your food…',
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700, color: _kGreen),
                ),
              ),
            ],
          ),
          if (_shownTips.isNotEmpty) ...[
            const SizedBox(height: 16),
            _tipsList(),
          ],
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 4,
              backgroundColor: _kGreen.withValues(alpha: 0.15),
              valueColor: const AlwaysStoppedAnimation(_kGreen),
            ),
          ),
        ],
      ),
    );
  }

  // Fixed-height auto-scrolling tip log: newest tip stays fully visible,
  // the oldest visible one is faded/clipped at the top edge as if scrolling off.
  Widget _tipsList() {
    return ShaderMask(
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, Colors.black],
        stops: [0.0, 0.5],
      ).createShader(rect),
      blendMode: BlendMode.dstIn,
      child: SizedBox(
        height: _tipRowHeight * 2.5,
        child: ClipRect(
          child: SingleChildScrollView(
            controller: _tipScrollCtrl,
            physics: const NeverScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _shownTips
                  .map((tip) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _FadingTipRow(key: ValueKey(tip), text: tip),
                      ))
                  .toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    bool showSpinner = false,
    Widget? extra,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (showSpinner)
                SizedBox(
                  width: 20, height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: color),
                )
              else
                Icon(icon, color: color, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(title,
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700, color: color)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(subtitle,
              style: const TextStyle(
                  fontSize: 13, color: Color(0xFF6B6B6B), height: 1.5)),
          if (extra != null) extra,
        ],
      ),
    );
  }

  // ── Result body ────────────────────────────────────────────────────────────

  Widget _resultBody() {
    if (_items.isEmpty) {
      return _infoCard(
        icon: Icons.search_off_rounded,
        color: Colors.orange,
        title: 'No food detected',
        subtitle: 'We couldn\'t identify any food. Try again with better lighting or a clearer angle.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Detected Food',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF1B1B1B))),
        const SizedBox(height: 4),
        const Text(
          'Tap to edit  ·  Swipe left to remove',
          style: TextStyle(fontSize: 12, color: Color(0xFF9E9E9E)),
        ),
        const SizedBox(height: 10),
        ..._items.map(_swipeableItemCard),
        const SizedBox(height: 16),
        _totalCard(),
      ],
    );
  }

  Widget _swipeableItemCard(_EditableItem item) {
    return Dismissible(
      key: ValueKey(item.uid),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmDelete(item.name),
      onDismissed: (_) => setState(() => _items.remove(item)),
      secondaryBackground: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Container(
          width: 42, height: 42,
          decoration: const BoxDecoration(
            color: Color(0xFFFFECE8),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.delete_outline_rounded, color: Color(0xFFE53935), size: 22),
        ),
      ),
      background: const SizedBox.shrink(),
      child: _itemCard(item),
    );
  }

  Future<bool?> _confirmDelete(String name) {
    return showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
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
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                  color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
            ),
            Container(
              width: 64, height: 64,
              decoration: const BoxDecoration(color: Color(0xFFFFECE8), shape: BoxShape.circle),
              child: const Icon(Icons.delete_outline_rounded, color: Color(0xFFE53935), size: 30),
            ),
            const SizedBox(height: 16),
            const Text('Remove Item',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
              '"${_capitalize(name)}" will be removed from this meal.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.black87,
                      side: BorderSide(color: Colors.grey.shade300),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Cancel',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE53935),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Remove',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openItemEdit(_EditableItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ItemEditSheet(
        item: item,
        onSave: (newQuantity) => setState(() => item.quantity = newQuantity),
      ),
    );
  }

  Widget _itemCard(_EditableItem item) {
    return GestureDetector(
      onTap: () => _openItemEdit(item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE8EDE8)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _capitalize(item.name),
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1B1B1B)),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _kGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${item.confidence.toStringAsFixed(0)}% match',
                    style: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w700, color: _kGreen),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F7F7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(item.isCountBased ? Icons.numbers_rounded : Icons.scale_outlined,
                      size: 15, color: const Color(0xFF6B6B6B)),
                  const SizedBox(width: 6),
                  Text(
                      item.isCountBased
                          ? '${item.quantity.toInt()} pcs'
                          : '${item.quantity.toInt()} g',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1B1B1B))),
                  const SizedBox(width: 14),
                  Container(width: 1, height: 14, color: const Color(0xFFDDDDDD)),
                  const SizedBox(width: 14),
                  const Icon(Icons.local_fire_department_rounded, size: 15, color: Color(0xFFFF6B35)),
                  const SizedBox(width: 6),
                  Text('${item.calories.toInt()} kcal',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1B1B1B))),
                  const Spacer(),
                  const Icon(Icons.edit_rounded, size: 14, color: Color(0xFFB0B0B0)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _macroBoxSmall('Protein', item.proteinG, const Color(0xFF4CAF50)),
                const SizedBox(width: 8),
                _macroBoxSmall('Carbs', item.carbsG, const Color(0xFFFF8F00)),
                const SizedBox(width: 8),
                _macroBoxSmall('Fat', item.fatG, const Color(0xFF9C27B0)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _macroBoxSmall(String label, double value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text('${value.toStringAsFixed(1)}g',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF888888))),
          ],
        ),
      ),
    );
  }

  Widget _totalCard() {
    final totalCalories = _items.fold(0.0, (s, i) => s + i.calories);
    final totalProtein = _items.fold(0.0, (s, i) => s + i.proteinG);
    final totalCarbs = _items.fold(0.0, (s, i) => s + i.carbsG);
    final totalFat = _items.fold(0.0, (s, i) => s + i.fatG);
    final totalGrams = _items.fold(0.0, (s, i) => s + i.effectiveGrams);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.donut_large_rounded, size: 18, color: _kGreen),
              const SizedBox(width: 6),
              const Text('Total Nutrition',
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w800, color: _kGreen)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _totalStatBox('Calories', totalCalories.toStringAsFixed(0), 'kcal',
                  const Color(0xFFFF6B35)),
              const SizedBox(width: 10),
              _totalStatBox('Protein', totalProtein.toStringAsFixed(1), 'g',
                  const Color(0xFF4CAF50)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _totalStatBox('Carbs', totalCarbs.toStringAsFixed(1), 'g',
                  const Color(0xFFFF8F00)),
              const SizedBox(width: 10),
              _totalStatBox('Fat', totalFat.toStringAsFixed(1), 'g',
                  const Color(0xFF9C27B0)),
            ],
          ),
          if (totalGrams > 0) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.scale_outlined, size: 14, color: Color(0xFF888888)),
                const SizedBox(width: 5),
                Text(
                  'Total weight: ${totalGrams.toInt()} g',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF888888)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _totalStatBox(String label, String value, String unit, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: value,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color),
                  ),
                  TextSpan(
                    text: ' $unit',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF888888))),
          ],
        ),
      ),
    );
  }

  Widget _bottomBar() {
    final bool done = _state == _DetectionState.completed ||
        _state == _DetectionState.failed ||
        _state == _DetectionState.timedOut;
    final bool canRetry =
        _state == _DetectionState.failed || _state == _DetectionState.timedOut;
    final bool canLog = _state == _DetectionState.completed && _items.isNotEmpty;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1B1B1B),
                  side: const BorderSide(color: Color(0xFFDDDDDD)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                child: Text(done ? 'Back' : 'Cancel',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            if (canRetry) ...[
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kGreen,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    elevation: 0,
                  ),
                  child: const Text('Retry',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ),
              ),
            ],
            if (canLog) ...[
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _isLogging ? null : _showMealTypePicker,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kGreen,
                    disabledBackgroundColor: _kGreen.withValues(alpha: 0.6),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    elevation: 0,
                  ),
                  child: _isLogging
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Log Food',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

// Tip row that fades in when first inserted into the tree.
class _FadingTipRow extends StatefulWidget {
  final String text;
  const _FadingTipRow({super.key, required this.text});

  @override
  State<_FadingTipRow> createState() => _FadingTipRowState();
}

class _FadingTipRowState extends State<_FadingTipRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _opacity = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: _kGreen.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded, size: 14, color: _kGreen),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.text,
              style: const TextStyle(
                  fontSize: 13, color: Color(0xFF5A5A5A), height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Edit-serving bottom sheet ─────────────────────────────────────────────────

class _ItemEditSheet extends StatefulWidget {
  final _EditableItem item;
  final void Function(double quantity) onSave;
  const _ItemEditSheet({required this.item, required this.onSave});

  @override
  State<_ItemEditSheet> createState() => _ItemEditSheetState();
}

class _ItemEditSheetState extends State<_ItemEditSheet> {
  late double _quantity;
  late final TextEditingController _ctrl;

  bool get _isCount => widget.item.isCountBased;
  double get _maxQuantity => _isCount ? 99.0 : 9999.0;

  @override
  void initState() {
    super.initState();
    _quantity = widget.item.quantity;
    _ctrl = TextEditingController(text: _quantity.toInt().toString());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _adjust(double delta) {
    final next = (_quantity + delta).clamp(1.0, _maxQuantity);
    setState(() {
      _quantity = next;
      _ctrl.text = next.toInt().toString();
    });
  }

  void _onText(String v) {
    final parsed = double.tryParse(v);
    if (parsed != null && parsed > 0) setState(() => _quantity = parsed);
  }

  double get _ratio    => _quantity / widget.item.originalQuantity;
  double get _calories => widget.item.originalCalories * _ratio;
  double get _protein  => widget.item.originalProteinG * _ratio;
  double get _carbs    => widget.item.originalCarbsG * _ratio;
  double get _fat      => widget.item.originalFatG * _ratio;

  String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF5F7F5),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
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

            // Title row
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
                    child: const Icon(Icons.arrow_back_ios_new_rounded,
                        size: 16, color: Color(0xFF1A1A1A)),
                  ),
                ),
                const Expanded(
                  child: Text(
                    'Edit Serving',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A1A)),
                  ),
                ),
                const SizedBox(width: 36), // balance back button
              ],
            ),
            const SizedBox(height: 16),

            // Header — name + live kcal
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF7E3),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48, height: 48,
                    decoration: BoxDecoration(
                      color: _kGreen.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.restaurant_rounded,
                        color: _kGreen, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _cap(widget.item.name),
                          style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A1A1A)),
                        ),
                        Text(
                          _isCount ? '${_quantity.toInt()} pcs' : '${_quantity.toInt()} g',
                          style: const TextStyle(
                              fontSize: 13, color: Color(0xFF888888)),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${_calories.toInt()}',
                        style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: _kGreen),
                      ),
                      const Text('kcal',
                          style: TextStyle(
                              fontSize: 12, color: Color(0xFF888888))),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Macro boxes
            Row(
              children: [
                _macroBox('Protein', _protein, const Color(0xFF4CAF50)),
                const SizedBox(width: 10),
                _macroBox('Carbs', _carbs, const Color(0xFFFF8F00)),
                const SizedBox(width: 10),
                _macroBox('Fat', _fat, const Color(0xFF9C27B0)),
              ],
            ),
            const SizedBox(height: 16),

            // Serving size input
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_isCount ? 'Piece count' : 'Serving size',
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF888888))),
                  const SizedBox(height: 12),
                  Row(
                    children: _isCount
                        ? [
                            _stepBtn('-5', () => _adjust(-5)),
                            const SizedBox(width: 8),
                            _stepBtn('-1', () => _adjust(-1)),
                            const SizedBox(width: 10),
                            Expanded(child: _quantityField()),
                            const SizedBox(width: 10),
                            _stepBtn('+1', () => _adjust(1)),
                            const SizedBox(width: 8),
                            _stepBtn('+5', () => _adjust(5)),
                          ]
                        : [
                            _stepBtn('-10', () => _adjust(-10)),
                            const SizedBox(width: 8),
                            _stepBtn('-5', () => _adjust(-5)),
                            const SizedBox(width: 10),
                            Expanded(child: _quantityField()),
                            const SizedBox(width: 10),
                            _stepBtn('+5', () => _adjust(5)),
                            const SizedBox(width: 8),
                            _stepBtn('+10', () => _adjust(10)),
                          ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Save button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  widget.onSave(_quantity);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kGreen,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  elevation: 0,
                ),
                child: const Text('Save Changes',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _macroBox(String label, double value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              '${value.toStringAsFixed(1)}g',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w800, color: color),
            ),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: Color(0xFF888888))),
          ],
        ),
      ),
    );
  }

  Widget _quantityField() {
    return TextField(
      controller: _ctrl,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      onChanged: _onText,
      decoration: InputDecoration(
        suffixText: _isCount ? 'pcs' : 'g',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _kGreen, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      ),
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
    );
  }

  Widget _stepBtn(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(label,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF555555))),
      ),
    );
  }
}
