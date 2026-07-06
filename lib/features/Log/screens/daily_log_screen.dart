import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/api_constants.dart';
import '../services/log_service.dart';
import '../services/ingredient_service.dart';
import '../services/meal_service.dart';
import '../models/food_item.dart';
import 'logFood.dart';
import '../../scan/screens/scan_food_screen.dart';

// ─── Colors ──────────────────────────────────────────────────────────────────
const _kTeal   = Color(0xFF8BC53F);
const _kPurple = Color(0xFF8E24AA);
const _kBg     = Colors.white;
const _kBorder = Color(0xFFE8EDE8);

const _typeColors = <String, Color>{
  'BREAKFAST': Color(0xFFFF8C42),
  'LUNCH':     Color(0xFF8BC53F),
  'DINNER':    Color(0xFF7E57C2),
  'SNACK':     Color(0xFFEC407A),
};

const _typeIcons = <String, IconData>{
  'BREAKFAST': Icons.wb_sunny_rounded,
  'LUNCH':     Icons.restaurant_rounded,
  'DINNER':    Icons.nights_stay_rounded,
  'SNACK':     Icons.cookie_outlined,
};

// ─── Local data models ────────────────────────────────────────────────────────

class _LoggedMeal {
  final String id;
  final String mealId;
  final String name;
  final String mealType;
  double portionMultiplier;
  double baseProtein;
  double baseCarbs;
  double baseFat;
  final String? imageUrl;
  final String? emoji;

  _LoggedMeal({
    required this.id,
    required this.mealId,
    required this.name,
    required this.mealType,
    required this.portionMultiplier,
    required this.baseProtein,
    required this.baseCarbs,
    required this.baseFat,
    this.imageUrl,
    this.emoji,
  });

  double get calories => (baseProtein * 4 + baseCarbs * 4 + baseFat * 9) * portionMultiplier;
  double get protein  => baseProtein * portionMultiplier;
  double get carbs    => baseCarbs   * portionMultiplier;
  double get fat      => baseFat     * portionMultiplier;

  factory _LoggedMeal.fromJson(Map<String, dynamic> j) {
    final m = j['meal'] as Map<String, dynamic>? ?? {};
    return _LoggedMeal(
      id:                j['id']?.toString() ?? '',
      mealId:            m['id']?.toString() ?? j['meal_id']?.toString() ?? '',
      name:              m['name']?.toString() ?? j['name']?.toString() ?? '',
      mealType:          (j['type'] ?? j['meal_type'])?.toString() ?? 'BREAKFAST',
      portionMultiplier: (j['portion_multiplier'] ?? 1).toDouble(),
      baseProtein:       (m['protein_grams'] ?? j['protein_grams'] ?? 0).toDouble(),
      baseCarbs:         (m['carb_grams']    ?? j['carb_grams']    ?? 0).toDouble(),
      baseFat:           (m['fat_grams']     ?? j['fat_grams']     ?? 0).toDouble(),
      imageUrl:          () {
        final r = (m['photo_url'] ?? m['image_url'] ?? j['photo_url'] ?? j['image_url'])?.toString();
        return (r != null && (r.startsWith('http://') || r.startsWith('https://'))) ? r : null;
      }(),
      emoji:             () {
        final r = (m['photo_url'] ?? m['image_url'] ?? j['photo_url'] ?? j['image_url'])?.toString();
        final isUrl = r != null && (r.startsWith('http://') || r.startsWith('https://'));
        return (m['emoji'] ?? j['emoji'])?.toString() ?? (!isUrl ? r : null);
      }(),
    );
  }
}

class _LoggedIngredient {
  final String id;
  final String ingredientId;
  String name;
  double quantity;
  final String unit;
  double calPer100;
  double protPer100;
  double carbPer100;
  double fatPer100;
  List<Portion> portions = const [];
  final String mealType;
  final String? imageUrl;
  final String? emoji;

  _LoggedIngredient({
    required this.id,
    required this.ingredientId,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.calPer100,
    required this.protPer100,
    required this.carbPer100,
    required this.fatPer100,
    this.mealType = 'BREAKFAST',
    this.imageUrl,
    this.emoji,
  });

  // quantity is logged in whatever unit the user picked (e.g. "pcs"), so it
  // must be converted to grams before scaling per-100g values — a raw
  // quantity/100 undercounts anything that isn't already in grams.
  double get grams {
    final massFactor = massUnitToGrams[unit];
    if (massFactor != null) return quantity * massFactor;
    for (final portion in portions) {
      if (portion.unit == unit) return quantity * portion.gramWeight;
    }
    return quantity;
  }

  double get calories => calPer100  * grams / 100;
  double get protein  => protPer100 * grams / 100;
  double get carbs    => carbPer100 * grams / 100;
  double get fat      => fatPer100  * grams / 100;

  factory _LoggedIngredient.fromJson(Map<String, dynamic> j) {
    final raw = j['ingredient'];
    final i = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    final rawImg = (i['photo_url'] ?? i['image_url'] ?? j['photo_url'] ?? j['image_url'])?.toString();
    final isNetworkUrl = rawImg != null && (rawImg.startsWith('http://') || rawImg.startsWith('https://'));
    return _LoggedIngredient(
      id:           j['id']?.toString() ?? '',
      ingredientId: i['id']?.toString() ?? j['ingredient_id']?.toString() ?? j['ingredientId']?.toString() ?? '',
      name:         (i['name'] ?? j['name'] ?? '') as String,
      quantity:     (j['quantity'] ?? 100).toDouble(),
      unit:         j['unit']?.toString() ?? 'g',
      mealType:     (j['type'] ?? j['meal_type'] ?? j['mealType'] ?? 'BREAKFAST').toString().toUpperCase(),
      calPer100:    (i['calories_per_100g'] ?? i['caloriesPer100g'] ?? j['calories_per_100g'] ?? 0).toDouble(),
      protPer100:   (i['protein_per_100g']  ?? i['proteinPer100g']  ?? j['protein_per_100g']  ?? 0).toDouble(),
      carbPer100:   (i['carbs_per_100g']    ?? i['carbsPer100g']    ?? j['carbs_per_100g']    ?? 0).toDouble(),
      fatPer100:    (i['fat_per_100g']      ?? i['fatPer100g']      ?? j['fat_per_100g']      ?? 0).toDouble(),
      imageUrl:     isNetworkUrl ? rawImg : null,
      emoji:        (i['emoji'] ?? j['emoji'])?.toString() ?? (!isNetworkUrl ? rawImg : null),
    );
  }
}

// ─── Main Screen ──────────────────────────────────────────────────────────────

class DailyLogScreen extends StatefulWidget {
  final DateTime? initialDate;

  const DailyLogScreen({super.key, this.initialDate});

  @override
  State<DailyLogScreen> createState() => _DailyLogScreenState();
}

class _DailyLogScreenState extends State<DailyLogScreen> {
  final _logService = LogService();

  late DateTime _date;
  List<_LoggedMeal>       _meals       = [];
  List<_LoggedIngredient> _ingredients = [];
  bool   _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _date = widget.initialDate ?? DateTime.now();
    _load();
  }

  // ── Data ────────────────────────────────────────────────────────────────────

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await _logService.getLogByDate(_date);
      final rawMeals = _extractList(data, ['meal_logs', 'mealLogs', 'meals']);
      final rawIngs  = _extractList(data, ['ingredient_logs', 'ingredientLogs', 'ingredients', 'history']);

      final meals = rawMeals.map(_LoggedMeal.fromJson).toList();

      final ingredients = rawIngs.map(_LoggedIngredient.fromJson).toList();

      // Fetch missing ingredient details in parallel. Also re-fetch whenever the
      // logged unit isn't a plain mass unit, since the list endpoint doesn't
      // include the per-ingredient portions (e.g. "pcs" -> grams) needed to
      // scale calories correctly.
      final ingredientService = IngredientService();
      final needsFetch = ingredients.where((ing) =>
          ((ing.name.isEmpty || ing.calPer100 == 0) || !massUnitToGrams.containsKey(ing.unit)) &&
          ing.ingredientId.isNotEmpty).toList();
      await Future.wait(needsFetch.map((ing) async {
        try {
          final fetched = await ingredientService.getIngredientById(ing.ingredientId);
          ing.name       = fetched.name;
          ing.calPer100  = fetched.kcalPer100;
          ing.protPer100 = fetched.proteinPer100;
          ing.carbPer100 = fetched.carbsPer100;
          ing.fatPer100  = fetched.fatPer100;
          ing.portions   = fetched.portions;
        } catch (_) {}
      }));

      // Fetch missing meal macros — trigger whenever computed calories are 0 and we have an ID
      final mealService = MealService();
      final needsMealFetch = meals.where((m) => m.calories == 0 && m.mealId.isNotEmpty).toList();
      await Future.wait(needsMealFetch.map((m) async {
        try {
          final fetched = await mealService.getMealById(m.mealId);
          m.baseProtein = fetched.proteinGrams;
          m.baseCarbs   = fetched.carbGrams;
          m.baseFat     = fetched.fatGrams;
        } catch (_) {}
      }));

      if (mounted) {
        setState(() {
          _meals       = meals;
          _ingredients = ingredients;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> _extractList(Map<String, dynamic> data, List<String> keys) {
    for (final k in keys) {
      final v = data[k];
      if (v is List) return v.cast<Map<String, dynamic>>();
    }
    return [];
  }

  // ── CRUD helpers ────────────────────────────────────────────────────────────

  Future<void> _deleteMeal(_LoggedMeal m) async {
    try {
      await _logService.deleteLoggedMeal(date: _date, logMealId: m.id);
      setState(() => _meals.removeWhere((x) => x.id == m.id));
    } catch (e) {
      _showError(e.toString());
    }
  }

  Future<void> _deleteIngredient(_LoggedIngredient i) async {
    try {
      await _logService.deleteLoggedIngredient(date: _date, logIngredientId: i.id);
      setState(() => _ingredients.removeWhere((x) => x.id == i.id));
    } catch (e) {
      _showError(e.toString());
    }
  }

  Future<void> _updateMeal(_LoggedMeal m, double portion) async {
    try {
      await _logService.updateLoggedMeal(
        date:              _date,
        logMealId:         m.id,
        mealType:          m.mealType,
        portionMultiplier: portion,
      );
      setState(() => m.portionMultiplier = portion);
    } catch (e) {
      _showError(e.toString());
    }
  }

  Future<void> _updateIngredient(_LoggedIngredient i, double qty) async {
    try {
      await _logService.updateLoggedIngredient(
        date:              _date,
        logIngredientId:   i.id,
        quantity:          qty,
        unit:              i.unit,
      );
      setState(() => i.quantity = qty);
    } catch (e) {
      _showError(e.toString());
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg.replaceAll('Exception: ', '')),
      backgroundColor: Colors.red,
    ));
  }

  // ── Derived ─────────────────────────────────────────────────────────────────

  double get _totalCal =>
      _meals.fold(0.0, (s, m) => s + m.calories) +
      _ingredients.fold(0.0, (s, i) => s + i.calories);

  int get _totalItems => _meals.length + _ingredients.length;

  // ── Date helpers ─────────────────────────────────────────────────────────────

  void _prevDay() { setState(() => _date = _date.subtract(const Duration(days: 1))); _load(); }
  void _nextDay() {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final next = _date.add(const Duration(days: 1));
    if (next.isBefore(tomorrow)) { setState(() => _date = next); _load(); }
  }

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  String get _dateLabel {
    final now   = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d     = DateTime(_date.year, _date.month, _date.day);
    if (d == today) return 'Today';
    if (d == today.subtract(const Duration(days: 1))) return 'Yesterday';
    const m = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${m[_date.month - 1]} ${_date.day}, ${_date.year}';
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: _buildAppBar(),
      body: _buildBody(),
      floatingActionButton: GestureDetector(
        onTap: _openAddScreen,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF6EAA2E), Color(0xFF8BC53F)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 8, offset: const Offset(0, 3)),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, color: Colors.white, size: 22),
              SizedBox(width: 8),
              Text('Add Food', style: TextStyle(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 15)),
            ],
          ),
        ),
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.black54),
        onPressed: () => Navigator.maybePop(context),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded, color: Color(0xFF8BC53F)),
            onPressed: _prevDay,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 4),
          Text(_dateLabel,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Color(0xFF8BC53F))),
          const SizedBox(width: 4),
          IconButton(
            icon: Icon(Icons.chevron_right_rounded,
                // Compare full dates, not just day-of-month — this used to
                // render "disabled" grey for any date sharing today's
                // day-of-month (e.g. viewing June 4 while today is July 4),
                // even though tapping still worked since _nextDay's own
                // guard already compares full dates correctly.
                color: _isToday(_date) ? Colors.grey[300] : const Color(0xFF8BC53F)),
            onPressed: _nextDay,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded, color: Color(0xFF8BC53F)),
          onPressed: _load,
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: _kTeal));
    if (_error != null) return _ErrorView(message: _error!, onRetry: _load);

    return RefreshIndicator(
      onRefresh: _load,
      color: _kTeal,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Summary bar
          SliverToBoxAdapter(child: _SummaryBar(totalCal: _totalCal, totalItems: _totalItems)),

          // ── Meals section ──────────────────────────────────────────
          if (_meals.isNotEmpty) ...[
            _SectionHeader(
              icon: Icons.restaurant_menu_rounded,
              title: 'Meals',
              count: _meals.length,
              color: _kPurple,
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _MealLogCard(
                    meal: _meals[i],
                    onEdit: () => _showEditMealSheet(_meals[i]),
                    onDelete: () => _confirmDelete(
                      context: ctx,
                      name: _meals[i].name,
                      onConfirm: () => _deleteMeal(_meals[i]),
                    ),
                  ),
                  childCount: _meals.length,
                ),
              ),
            ),
          ],

          // ── Ingredients grouped by meal type ──────────────────────
          ..._buildMealSections(),

          // Empty state
          if (_meals.isEmpty && _ingredients.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.no_meals_rounded, size: 56, color: Colors.grey[300]),
                    const SizedBox(height: 12),
                    const Text('Nothing logged yet',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.grey)),
                    const SizedBox(height: 6),
                    const Text('Tap + Add Food to log meals or ingredients',
                        style: TextStyle(fontSize: 13, color: Colors.grey)),
                  ],
                ),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 80)),
        ],
      ),
    );
  }

  // ── Dialogs / sheets ─────────────────────────────────────────────────────────

  void _openAddScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FoodLogScreen(
          mealTitle: 'Breakfast',
          mealEmoji: '🍽',
          items: const [],
          logDate: _date,
          onScanCamera: _onScanFoodTap,
          onDone: _syncAddedItems,
        ),
      ),
    );
  }

  String _toApiMealType(String title) {
    switch (title.toLowerCase()) {
      case 'breakfast': return 'BREAKFAST';
      case 'lunch':     return 'LUNCH';
      case 'dinner':    return 'DINNER';
      case 'snack':
      case 'snacks':    return 'SNACK';
      default:          return 'BREAKFAST';
    }
  }

  // FoodLogScreen only actually posts to the backend for items added via its
  // Favourites/Meals tabs (those await the network call before returning).
  // Items added via the plain ingredient search/browse tab are local-only —
  // FoodLogScreen's own docs say the caller is responsible for logging
  // those. nutrationHome.dart's caller does this via DashboardCubit's
  // _syncLog; this screen used to just discard `addedItems` and reload,
  // which silently dropped every ingredient added that way.
  Future<void> _syncAddedItems(List<FoodItem> addedItems, String mealType) async {
    final toLog = addedItems.where((i) => i.logId == null);
    for (final item in toLog) {
      try {
        await _logService.logIngredient(
          date: _date,
          ingredientId: item.id,
          quantity: item.quantity,
          unit: item.unit,
          mealType: _toApiMealType(item.logMealType ?? mealType),
        );
      } catch (_) {
        // Best-effort — _load() below just won't show this one; matches
        // this screen's existing best-effort error handling elsewhere.
      }
    }
    if (mounted) _load();
  }

  Future<void> _onScanFoodTap() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScanFoodScreen()),
    );
    if (mounted) _load();
  }

  static const _mealOrder = ['BREAKFAST', 'LUNCH', 'DINNER', 'SNACK'];
  static const _mealLabels = {
    'BREAKFAST': 'Breakfast',
    'LUNCH':     'Lunch',
    'DINNER':    'Dinner',
    'SNACK':     'Snacks',
  };
  static const _mealIcons = {
    'BREAKFAST': Icons.wb_sunny_rounded,
    'LUNCH':     Icons.restaurant_rounded,
    'DINNER':    Icons.nights_stay_rounded,
    'SNACK':     Icons.cookie_outlined,
  };
  static const _mealColors = {
    'BREAKFAST': Color(0xFFFF8C42),
    'LUNCH':     Color(0xFF8BC53F),
    'DINNER':    Color(0xFF7E57C2),
    'SNACK':     Color(0xFFEC407A),
  };

  List<Widget> _buildMealSections() {
    final sections = <Widget>[];
    for (final type in _mealOrder) {
      final items = _ingredients.where((i) => i.mealType == type).toList();
      if (items.isEmpty) continue;
      final color = _mealColors[type]!;
      sections.add(_SectionHeader(
        icon: _mealIcons[type]!,
        title: _mealLabels[type]!,
        count: items.length,
        color: color,
      ));
      sections.add(SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (ctx, i) => _IngredientLogCard(
              ingredient: items[i],
              accent: color,
              onEdit: () => _showEditIngredientSheet(items[i]),
              onDelete: () => _confirmDelete(
                context: ctx,
                name: items[i].name,
                onConfirm: () => _deleteIngredient(items[i]),
              ),
            ),
            childCount: items.length,
          ),
        ),
      ));
    }
    return sections;
  }

  void _showEditMealSheet(_LoggedMeal meal) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditMealSheet(
        meal: meal,
        onSave: (portion) => _updateMeal(meal, portion),
      ),
    );
  }

  void _showEditIngredientSheet(_LoggedIngredient ing) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditIngredientSheet(
        ingredient: ing,
        onSave: (qty) => _updateIngredient(ing, qty),
      ),
    );
  }

  Future<void> _confirmDelete({
    required BuildContext context,
    required String name,
    required VoidCallback onConfirm,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Remove from log', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Text('Remove "$name" from today\'s log?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Remove', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed == true) onConfirm();
  }
}

// ─── Summary Bar ─────────────────────────────────────────────────────────────

class _SummaryBar extends StatelessWidget {
  final double totalCal;
  final int totalItems;

  const _SummaryBar({required this.totalCal, required this.totalItems});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _kTeal.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kTeal.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.local_fire_department_rounded, color: Color(0xFFFF6B35), size: 20),
          const SizedBox(width: 6),
          Text('${totalCal.toInt()} kcal total',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
          const Spacer(),
          Icon(Icons.fastfood_rounded, color: Colors.grey[500], size: 16),
          const SizedBox(width: 4),
          Text('$totalItems item${totalItems == 1 ? '' : 's'}',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey[600])),
        ],
      ),
    );
  }
}

// ─── Section Header ───────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final int count;
  final Color color;

  const _SectionHeader({required this.icon, required this.title, required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(title,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color, letterSpacing: 0.3)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('$count', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Meal Log Card ────────────────────────────────────────────────────────────

class _MealLogCard extends StatelessWidget {
  final _LoggedMeal meal;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MealLogCard({required this.meal, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final accent = _typeColors[meal.mealType.toUpperCase()] ?? _kPurple;
    final icon   = _typeIcons[meal.mealType.toUpperCase()]  ?? Icons.restaurant_menu_rounded;

    return _LogCard(
      accent: accent,
      icon: icon,
      imageUrl: meal.imageUrl,
      emoji: meal.emoji,
      name: meal.name,
      badge: meal.mealType,
      subtitle: '×${meal.portionMultiplier.toStringAsFixed(1)} portion',
      calories: meal.calories,
      protein: meal.protein,
      carbs: meal.carbs,
      fat: meal.fat,
      onEdit: onEdit,
      onDelete: onDelete,
    );
  }
}

// ─── Ingredient Log Card ──────────────────────────────────────────────────────

class _IngredientLogCard extends StatelessWidget {
  final _LoggedIngredient ingredient;
  final Color accent;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _IngredientLogCard({
    required this.ingredient,
    required this.accent,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return _LogCard(
      accent: accent,
      icon: Icons.eco_rounded,
      imageUrl: ingredient.imageUrl,
      emoji: ingredient.emoji,
      name: ingredient.name,
      badge: null,
      subtitle: '${ingredient.quantity.toInt()} ${ingredient.unit}',
      calories: ingredient.calories,
      protein: ingredient.protein,
      carbs: ingredient.carbs,
      fat: ingredient.fat,
      onEdit: onEdit,
      onDelete: onDelete,
    );
  }
}

// ─── Shared Log Card ──────────────────────────────────────────────────────────

class _LogCard extends StatelessWidget {
  final Color accent;
  final IconData icon;
  final String? imageUrl;
  final String? emoji;
  final String name;
  final String? badge;
  final String subtitle;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _LogCard({
    required this.accent,
    required this.icon,
    this.imageUrl,
    this.emoji,
    required this.name,
    required this.badge,
    required this.subtitle,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onEdit,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Icon / image / emoji
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 44, height: 44,
                    color: accent.withValues(alpha: 0.12),
                    child: imageUrl != null && imageUrl!.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: imageUrl!,
                            cacheKey: ApiConstants.imageCacheKey(imageUrl!),
                            fit: BoxFit.cover,
                            placeholder: (ctx, url) => Center(child: SizedBox(width: 18, height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: accent))),
                            errorWidget: (ctx, url, e) => Icon(icon, size: 22, color: accent),
                          )
                        : emoji != null && emoji!.isNotEmpty
                            ? Center(child: Text(emoji!, style: const TextStyle(fontSize: 24)))
                            : Icon(icon, size: 22, color: accent),
                  ),
                ),
                const SizedBox(width: 12),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(name,
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
                          ),
                          if (badge != null) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(badge!,
                                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: accent)),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.local_fire_department_rounded, size: 12, color: Color(0xFFFF6B35)),
                          const SizedBox(width: 2),
                          Text('${calories.toInt()} kcal',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFFF6B35))),
                          const SizedBox(width: 8),
                          _MacroChip('P', protein, const Color(0xFF8BC53F)),
                          const SizedBox(width: 4),
                          _MacroChip('C', carbs, const Color(0xFF2196F3)),
                          const SizedBox(width: 4),
                          _MacroChip('F', fat, const Color(0xFFFF9800)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Actions
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _IconBtn(icon: Icons.edit_rounded, color: accent, onTap: onEdit),
                    const SizedBox(height: 4),
                    _IconBtn(icon: Icons.delete_outline_rounded, color: Colors.red.shade300, onTap: onDelete),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MacroChip extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _MacroChip(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Text('$label ${value.toStringAsFixed(1)}g',
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color));
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _IconBtn({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30, height: 30,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: color),
      ),
    );
  }
}

// ─── Edit Meal Sheet ──────────────────────────────────────────────────────────

class _EditMealSheet extends StatefulWidget {
  final _LoggedMeal meal;
  final void Function(double portion) onSave;

  const _EditMealSheet({required this.meal, required this.onSave});

  @override
  State<_EditMealSheet> createState() => _EditMealSheetState();
}

class _EditMealSheetState extends State<_EditMealSheet> {
  late TextEditingController _ctrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.meal.portionMultiplier.toString());
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final accent = _typeColors[widget.meal.mealType.toUpperCase()] ?? _kPurple;

    return _Sheet(
      title: 'Edit Portion',
      subtitle: widget.meal.name,
      accent: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Portion multiplier', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey)),
          const SizedBox(height: 8),
          _presetRow([0.5, 1.0, 1.5, 2.0], (v) => _ctrl.text = v.toString()),
          const SizedBox(height: 12),
          _NumberField(controller: _ctrl, label: 'Custom multiplier (e.g. 1.5)'),
          const SizedBox(height: 20),
          _SaveButton(
            saving: _saving,
            onTap: () async {
              final v = double.tryParse(_ctrl.text.trim());
              if (v == null || v <= 0) return;
              setState(() => _saving = true);
              widget.onSave(v);
              if (mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  Widget _presetRow(List<double> presets, void Function(double) onTap) {
    return Row(
      children: presets.map((v) => Expanded(
        child: Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: () { onTap(v); setState(() {}); },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: _ctrl.text == v.toString() ? _kTeal : Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _ctrl.text == v.toString() ? _kTeal : _kBorder),
              ),
              child: Center(
                child: Text('×$v',
                    style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700,
                      color: _ctrl.text == v.toString() ? Colors.white : const Color(0xFF1A1A1A),
                    )),
              ),
            ),
          ),
        ),
      )).toList(),
    );
  }
}

// ─── Edit Ingredient Sheet ────────────────────────────────────────────────────

class _EditIngredientSheet extends StatefulWidget {
  final _LoggedIngredient ingredient;
  final void Function(double qty) onSave;

  const _EditIngredientSheet({required this.ingredient, required this.onSave});

  @override
  State<_EditIngredientSheet> createState() => _EditIngredientSheetState();
}

class _EditIngredientSheetState extends State<_EditIngredientSheet> {
  late TextEditingController _ctrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.ingredient.quantity.toStringAsFixed(0));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final unit = widget.ingredient.unit;
    return _Sheet(
      title: 'Edit Quantity',
      subtitle: widget.ingredient.name,
      accent: _kTeal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Quantity ($unit)', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey)),
          const SizedBox(height: 8),
          _presetRow([50, 100, 150, 200], (v) => _ctrl.text = v.toString()),
          const SizedBox(height: 12),
          _NumberField(controller: _ctrl, label: 'Custom amount in $unit'),
          const SizedBox(height: 20),
          _SaveButton(
            saving: _saving,
            onTap: () async {
              final v = double.tryParse(_ctrl.text.trim());
              if (v == null || v <= 0) return;
              setState(() => _saving = true);
              widget.onSave(v);
              if (mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  Widget _presetRow(List<int> presets, void Function(int) onTap) {
    return Row(
      children: presets.map((v) => Expanded(
        child: Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: () { onTap(v); setState(() {}); },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: _ctrl.text == v.toString() ? _kTeal : Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _ctrl.text == v.toString() ? _kTeal : _kBorder),
              ),
              child: Center(
                child: Text('${v}g',
                    style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700,
                      color: _ctrl.text == v.toString() ? Colors.white : const Color(0xFF1A1A1A),
                    )),
              ),
            ),
          ),
        ),
      )).toList(),
    );
  }
}

// ─── Shared sheet scaffold ────────────────────────────────────────────────────

class _Sheet extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color accent;
  final Widget child;

  const _Sheet({required this.title, required this.subtitle, required this.accent, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: accent)),
            const SizedBox(height: 4),
            Text(subtitle,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  final TextEditingController controller;
  final String label;

  const _NumberField({required this.controller, required this.label});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 13, color: Colors.grey),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _kTeal, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  final bool saving;
  final VoidCallback onTap;

  const _SaveButton({required this.saving, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: saving ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: _kTeal,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        child: saving
            ? const SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Text('Save', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

// ─── Error view ───────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: TextButton.styleFrom(foregroundColor: _kTeal),
            ),
          ],
        ),
      ),
    );
  }
}
