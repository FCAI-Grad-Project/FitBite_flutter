import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/widgets/custom_bottom_nav.dart';
import '../../Log/screens/logFood.dart' as log_screen;
import '../../Log/screens/daily_log_screen.dart';
import '../../Log/models/food_item.dart';
import '../../Log/services/log_service.dart';
import '../../Log/services/ingredient_service.dart';
import '../../Log/screens/food_details_sheet.dart' as detail;
import '../models/nutrition_model.dart';
import 'water_screen.dart';
import 'body_measurements_screen.dart';
import '../../profile/services/profile_service.dart';
import '../../profile/screens/user_profile_screen.dart';
import '../../recipes/screens/recipes_screen.dart';
import '../../auth/screens/login.dart';
import '../../auth/services/auth.dart';
import '../services/water_service.dart';
import '../services/body_service.dart';
import '../services/user_settings_service.dart';

class _LoggedMeal {
  final String logId;
  final String mealId;
  final String name;
  final double totalCalories;
  final String mealType;
  double portionMultiplier;

  _LoggedMeal({
    required this.logId,
    required this.mealId,
    required this.name,
    required this.totalCalories,
    required this.mealType,
    required this.portionMultiplier,
  });

  double get kcal => totalCalories * portionMultiplier;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _date = DateTime.now();
  int _navIndex = 0;
  bool _logLoading = false;

  int _waterMl = 0;
  UserSettings _userSettings = UserSettings.defaults;
  final _settingsService = UserSettingsService();

  double _weightKg = 0;
  double _heightCm = 0;
  double _waistCm  = 0;

  final _logService = LogService();
  final _waterService = WaterService();

  final Map<MealType, bool> _expanded = {
    MealType.breakfast: false,
    MealType.lunch: false,
    MealType.dinner: false,
    MealType.snacks: false,
  };

  final Map<MealType, List<FoodItem>> _mealItems = {
    MealType.breakfast: [],
    MealType.lunch: [],
    MealType.dinner: [],
    MealType.snacks: [],
  };

  final Map<MealType, List<_LoggedMeal>> _mealLogs = {
    MealType.breakfast: [],
    MealType.lunch: [],
    MealType.dinner: [],
    MealType.snacks: [],
  };

  int _calGoal = 0;
  double _proteinGoal = 0;
  double _fatGoal = 0;
  double _carbGoal = 0;

  List<FoodItem> get _allItems => _mealItems.values.expand((l) => l).toList();
  int get _totalCal {
    final ingredientCal = _allItems.fold(0, (s, f) => s + f.scaledKcal(f.quantity).toInt());
    final mealCal = _mealLogs.values.expand((l) => l).fold(0.0, (s, m) => s + m.kcal);
    return ingredientCal + mealCal.toInt();
  }
  double get _totalProtein => _allItems.fold(0.0, (s, f) => s + f.scaledProtein(f.quantity));
  double get _totalFat => _allItems.fold(0.0, (s, f) => s + f.scaledFat(f.quantity));
  double get _totalCarb => _allItems.fold(0.0, (s, f) => s + f.scaledCarbs(f.quantity));

  List<FoodItem> _itemsFor(MealType m) => _mealItems[m]!;

  @override
  void initState() {
    super.initState();
    _loadLog();
    _loadWaterData();
    _loadSettings();
    _loadProfileData();
    _loadBodyData();
  }

  void _changeDate(int d) {
    setState(() => _date = _date.add(Duration(days: d)));
    _loadLog();
    _loadWaterData();
    _loadBodyData();
  }

  Future<void> _loadSettings() async {
    final settings = await _settingsService.getSettings();
    if (mounted) setState(() => _userSettings = settings);
  }

  Future<void> _loadWaterData() async {
    final waterMl = await _waterService.getWaterForDate(_date);
    if (mounted) setState(() => _waterMl = waterMl);
  }

  Future<void> _addCupFromCard() async {
    final cupMl = _userSettings.cupSizeMl;
    final before = _waterMl;
    setState(() => _waterMl += cupMl);
    final newTotal = await _waterService.addWater(_date, cupMl);
    if (mounted) setState(() => _waterMl = newTotal ?? before);
  }

  Future<void> _loadProfileData() async {
    try {
      final profile = await ProfileService().getMe();
      if (!mounted) return;
      final w = profile.weight, h = profile.height, a = profile.age.toDouble();
      final isMale = profile.gender.toLowerCase() == 'male';
      final bmr = 10 * w + 6.25 * h - 5 * a + (isMale ? 5.0 : -161.0);
      double tdee = (bmr * _activityFactor(profile.activityLevel)).clamp(1200, 5000);
      if (profile.progressPace.toUpperCase().contains('LOSE')) tdee -= 400;
      else if (profile.progressPace.toUpperCase().contains('GAIN')) tdee += 400;
      tdee = tdee.clamp(1200, 5000);
      setState(() {
        if (_weightKg == 0) _weightKg = profile.weight;
        if (_heightCm == 0) _heightCm = profile.height;
        if (_waistCm  == 0) _waistCm  = profile.waistCm;
        _calGoal     = tdee.round();
        _proteinGoal = tdee * 0.30 / 4;
        _fatGoal     = tdee * 0.25 / 9;
        _carbGoal    = tdee * 0.45 / 4;
      });
    } catch (_) {}
  }

  double _activityFactor(String level) {
    switch (level.toUpperCase()) {
      case 'SEDENTARY':         return 1.2;
      case 'LIGHTLY_ACTIVE':    return 1.375;
      case 'MODERATELY_ACTIVE': return 1.55;
      case 'VERY_ACTIVE':       return 1.725;
      case 'EXTRA_ACTIVE':      return 1.9;
      default:                  return 1.55;
    }
  }

  Future<void> _loadBodyData() async {
    try {
      final entry = await BodyService().getBodyForDate(_date);
      if (mounted && entry != null) {
        setState(() {
          _weightKg = entry.weightKg;
          _heightCm = entry.heightCm;
          _waistCm  = entry.waistCm;
        });
      }
    } catch (_) {}
  }

  void _openBodyScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BodyMeasurementsScreen(
          date: _date,
          initialWeight: _weightKg,
          initialHeight: _heightCm,
          initialWaist: _waistCm,
          onSaved: (weight, height, waist) {
            setState(() {
              _weightKg = weight;
              _heightCm = height;
              _waistCm  = waist;
            });
          },
        ),
      ),
    ).then((_) => _loadBodyData());
  }

  void _openWaterScreen() async {
    await _loadWaterData();
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WaterScreen(
          date: _date,
          initialWaterMl: _waterMl,
          settings: _userSettings,
          onChanged: (waterMl, settings) {
            setState(() {
              _waterMl      = waterMl;
              _userSettings = settings;
            });
          },
          onAddToBackend: (amount) => _waterService.addWater(_date, amount),
          onRemoveFromBackend: (amount) => _waterService.removeWater(_date, amount),
        ),
      ),
    ).then((_) => _loadWaterData());
  }

  MealType _parseMealType(String s) {
    switch (s.toUpperCase()) {
      case 'LUNCH':   return MealType.lunch;
      case 'DINNER':  return MealType.dinner;
      case 'SNACK':
      case 'SNACKS':  return MealType.snacks;
      default:        return MealType.breakfast;
    }
  }

  String _mealTypeStr(MealType type) {
    switch (type) {
      case MealType.breakfast: return 'BREAKFAST';
      case MealType.lunch:     return 'LUNCH';
      case MealType.dinner:    return 'DINNER';
      case MealType.snacks:    return 'SNACK';
    }
  }

  Future<void> _loadLog() async {
    setState(() => _logLoading = true);
    try {
      final results = await Future.wait([
        _logService.getLogByDate(_date),
        _logService.getMealLogs(_date),
      ]);
      final log          = results[0] as Map<String, dynamic>;
      final mealLogsData = results[1] as List<Map<String, dynamic>>;

      final newMealItems = {
        MealType.breakfast: <FoodItem>[],
        MealType.lunch:     <FoodItem>[],
        MealType.dinner:    <FoodItem>[],
        MealType.snacks:    <FoodItem>[],
      };

      // Parse ingredient logs
      final rawIng = log['ingredient_logs'] ?? log['ingredientLogs'] ?? log['ingredients'];
      final rawIngredients = rawIng is List ? rawIng : <dynamic>[];

      for (final entry in rawIngredients) {
        final e = entry as Map<String, dynamic>;

        final ing          = e['ingredient'] as Map<String, dynamic>? ?? {};
        final logId        = e['id']?.toString();
        final ingredientId = ing['id']?.toString() ?? e['ingredient_id']?.toString() ?? '';
        var   name         = (ing['name'] ?? e['name'] ?? '') as String;
        var   kcal100      = (ing['calories_per_100g'] ?? ing['caloriesPer100g'] ?? e['calories_per_100g'] ?? 0).toDouble();
        var   carb100      = (ing['carbs_per_100g']    ?? ing['carbsPer100g']    ?? e['carbs_per_100g']    ?? 0).toDouble();
        var   protein100   = (ing['protein_per_100g']  ?? ing['proteinPer100g']  ?? e['protein_per_100g']  ?? 0).toDouble();
        var   fat100       = (ing['fat_per_100g']      ?? ing['fatPer100g']      ?? e['fat_per_100g']      ?? 0).toDouble();
        final unit         = (e['unit'] ?? 'g') as String;
        final quantity     = (e['quantity'] ?? 100).toDouble();
        final mealType = _parseMealType((e['meal_type'] ?? e['mealType'] ?? 'BREAKFAST') as String);

        if (name.isEmpty && ingredientId.isNotEmpty) {
          try {
            final fetched = await IngredientService().getIngredientById(ingredientId);
            name      = fetched.name;
            kcal100   = fetched.kcalPer100;
            carb100   = fetched.carbsPer100;
            protein100= fetched.proteinPer100;
            fat100    = fetched.fatPer100;
          } catch (_) {}
        }

        newMealItems[mealType]!.add(FoodItem(
          id:            ingredientId,
          name:          name,
          kcalPer100:    kcal100,
          carbsPer100:   carb100,
          proteinPer100: protein100,
          fatPer100:     fat100,
          unit:          unit,
          quantity:      quantity,
          isAdded:       true,
          logId:         logId,
        ));
      }

      // Parse meal logs from dedicated endpoint
      final newMealLogs = {
        MealType.breakfast: <_LoggedMeal>[],
        MealType.lunch:     <_LoggedMeal>[],
        MealType.dinner:    <_LoggedMeal>[],
        MealType.snacks:    <_LoggedMeal>[],
      };
      for (final e in mealLogsData) {
        final meal = e['meal'] as Map<String, dynamic>? ?? {};
        final mealType = _parseMealType((e['meal_type'] ?? e['mealType'] ?? 'BREAKFAST') as String);
        newMealLogs[mealType]!.add(_LoggedMeal(
          logId:             e['id']?.toString() ?? '',
          mealId:            meal['id']?.toString() ?? '',
          name:              meal['name'] ?? '',
          totalCalories:     (meal['total_calories'] ?? meal['totalCalories'] ?? 0).toDouble(),
          mealType:          (e['meal_type'] ?? e['mealType'] ?? 'BREAKFAST') as String,
          portionMultiplier: (e['portion_multiplier'] ?? e['portionMultiplier'] ?? 1.0).toDouble(),
        ));
      }

      setState(() {
        for (final type in MealType.values) {
          _mealItems[type] = newMealItems[type]!;
          _mealLogs[type]  = newMealLogs[type]!;
        }
      });
    } catch (e) {
      debugPrint("Error loading log: $e");
    } finally {
      setState(() => _logLoading = false);
    }
  }

  // Sync added/removed items with the API (fire-and-forget)
  void _syncLog(MealType type, List<FoodItem> oldItems, List<FoodItem> newItems) async {
    // Only log items that are truly new (no logId AND not already in old list by ingredient id)
    final oldIngredientIds = oldItems.where((i) => i.logId != null).map((i) => i.id).toSet();
    final toLog = newItems.where((i) => i.logId == null && !oldIngredientIds.contains(i.id)).toList();
    debugPrint("_syncLog: ${toLog.length} new items to log for $type");

    for (final item in toLog) {
      debugPrint("Logging: ${item.name} | id=${item.id} | qty=${item.quantity} | unit=${item.unit}");
      try {
        final result = await _logService.logIngredient(
          date:         _date,
          ingredientId: item.id,
          quantity:     item.quantity,
          unit:         item.unit,
          mealType:     _mealTypeStr(type),
        );
        item.logId = result['id']?.toString();
        debugPrint("Logged OK → logId=${item.logId}");
      } catch (e) {
        debugPrint("FAILED to log ${item.name}: $e");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Failed to save ${item.name}: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: Colors.red,
          ));
        }
      }
    }

    // Delete items removed by the user
    final newIds = newItems.map((i) => i.id).toSet();
    for (final old in oldItems) {
      if (!newIds.contains(old.id) && old.logId != null) {
        debugPrint("Deleting: ${old.name} | logId=${old.logId}");
        try {
          await _logService.deleteLoggedIngredient(
            date:            _date,
            logIngredientId: old.logId!,
          );
          debugPrint("Deleted OK");
        } catch (e) {
          debugPrint("FAILED to delete ${old.name}: $e");
        }
      }
    }
  }

  String get _dateLabel {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final d = _date;
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}  •  ${days[d.weekday - 1]}';
  }

  void _navigateToAddFood(MealType type, String label, String emoji) {
    final oldItems = List<FoodItem>.from(_mealItems[type]!);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => log_screen.FoodLogScreen(
          mealTitle: label,
          mealEmoji: emoji,
          logDate: _date,
          items: List.from(_mealItems[type]!),
          onDone: (addedItems) {
            setState(() => _mealItems[type] = addedItems);
            _syncLog(type, oldItems, addedItems);
          },
        ),
      ),
    ).then((_) => _loadLog());
  }

  @override
  Widget build(BuildContext context) {
    const kBg = Color(0xFFF5F7F5);
    const kGreen = Color(0xFF66BB6A);

    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              _header(),
              const SizedBox(height: 12),
              _dateNav(),
              const SizedBox(height: 16),
              if (_logLoading)
                const LinearProgressIndicator(color: Color(0xFF2DC5A2), backgroundColor: Color(0xFFE0F7F3)),
              _calorieCard(),
              const SizedBox(height: 20),
              _dailyLog(),
              const SizedBox(height: 20),
              _AnimatedWaterCard(
                waterMl: _waterMl,
                goalMl: _userSettings.waterGoalMl,
                cupSizeMl: _userSettings.cupSizeMl,
                onTap: _openWaterScreen,
                onAddCup: () => _addCupFromCard(),
              ),
              const SizedBox(height: 20),
              _BodyCard(
                weightKg: _weightKg,
                heightCm: _heightCm,
                waistCm:  _waistCm,
                onTap:    _openBodyScreen,
              ),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
      bottomNavigationBar: CustomBottomNav(
        currentIndex: _navIndex,
        onTap: _handleNavTap,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: kGreen,
        elevation: 4,
        shape: const CircleBorder(),
        child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  void _handleNavTap(int index) {
    if (index == _navIndex) return;
    if (index == 1) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const RecipesScreen()));
      return;
    }
    if (index == 2 || index == 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Coming soon!'), duration: Duration(seconds: 1)),
      );
      return;
    }
    setState(() => _navIndex = index);
  }

  Future<void> _logout() async {
    await AuthService().logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Widget _header() => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      const Text(
        'FitBite',
        style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A)),
      ),
      PopupMenuButton<String>(
        onSelected: (value) {
          if (value == 'profile') {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const UserProfilePage()));
          } else if (value == 'logout') {
            _logout();
          }
        },
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        itemBuilder: (_) => [
          const PopupMenuItem(
            value: 'profile',
            child: Row(children: [
              Icon(Icons.person_outline, size: 18, color: Color(0xFF2E7D32)),
              SizedBox(width: 10),
              Text('Profile'),
            ]),
          ),
          const PopupMenuItem(
            value: 'logout',
            child: Row(children: [
              Icon(Icons.logout, size: 18, color: Colors.red),
              SizedBox(width: 10),
              Text('Logout', style: TextStyle(color: Colors.red)),
            ]),
          ),
        ],
        child: const CircleAvatar(
          radius: 21,
          backgroundColor: Color(0xFFE8F5E9),
          child: Icon(Icons.person, color: Color(0xFF2E7D32), size: 22),
        ),
      ),
    ],
  );

  Widget _dateNav() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      _arrowBtn(Icons.chevron_left, () => _changeDate(-1)),
      const SizedBox(width: 10),
      Text(_dateLabel, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF444444))),
      const SizedBox(width: 10),
      _arrowBtn(Icons.chevron_right, () => _changeDate(1)),
    ],
  );

  Widget _arrowBtn(IconData icon, VoidCallback fn) => GestureDetector(
    onTap: fn,
    child: Container(
      width: 32, height: 32,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFE8EDE8))),
      child: Icon(icon, size: 20, color: Colors.grey[400]),
    ),
  );

  Widget _calorieCard() {
    final calPct = _calGoal > 0 ? (_totalCal / _calGoal).clamp(0.0, 1.0) : 0.0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFE8EDE8))),
      child: Column(
        children: [
          SizedBox(
            height: 110,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(size: const Size(200, 110), painter: _GaugePainter(progress: calPct)),
                Positioned(
                  bottom: 6,
                  child: Column(
                    children: [
                      Text('${(calPct * 100).round()}%', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
                      Text('$_totalCal / $_calGoal kcal', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: MacroMiniCard(label: 'Protein', value: _totalProtein, goal: _proteinGoal, barColor: const Color(0xFF7E57C2), trackColor: const Color(0xFFEDE7F6), labelColor: const Color(0xFF7E57C2))),
              const SizedBox(width: 8),
              Expanded(child: MacroMiniCard(label: 'Fat', value: _totalFat, goal: _fatGoal, barColor: const Color(0xFFFF8C42), trackColor: const Color(0xFFFFF0E6), labelColor: const Color(0xFFFF8C42))),
              const SizedBox(width: 8),
              Expanded(child: MacroMiniCard(label: 'Carb', value: _totalCarb, goal: _carbGoal, barColor: const Color(0xFFFFB300), trackColor: const Color(0xFFFFF8E1), labelColor: const Color(0xFF9A6E00))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dailyLog() {
    const meals = [
      (MealType.breakfast, 'Breakfast', '🌅'),
      (MealType.lunch, 'Lunch', '☀️'),
      (MealType.dinner, 'Dinner', '🌙'),
      (MealType.snacks, 'Snacks', '🍎'),
    ];

    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFE8EDE8))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Daily Log', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DailyLogScreen(initialDate: _date),
                    ),
                  ).then((_) => _loadLog()),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('View All', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF2DC5A2))),
                      SizedBox(width: 2),
                      Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Color(0xFF2DC5A2)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ...meals.map((m) => _mealSection(m.$1, m.$2, m.$3)),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _mealSection(MealType type, String label, String emoji) {
    final items = _itemsFor(type);
    final isOpen = _expanded[type]!;
    final totalKcal = items.fold(0, (s, f) => s + f.scaledKcal(f.quantity).toInt()) +
        _mealLogs[type]!.fold(0, (s, m) => s + m.kcal.toInt());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => setState(() => _expanded[type] = !isOpen),
          child: Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: const Color(0xFFF8FBF8), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE8EDE8))),
            child: Row(
              children: [
                Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF66BB6A), shape: BoxShape.circle)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
                      Text('$totalKcal kcal', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF2E7D32))),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => _navigateToAddFood(type, label, emoji),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: Color(0xFF66BB6A), shape: BoxShape.circle),
                    child: const Icon(Icons.add, color: Colors.white, size: 25),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(isOpen ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, size: 18, color: Colors.grey),
              ],
            ),
          ),
        ),
        if (isOpen) ...[
          const SizedBox(height: 8),
          if (items.isEmpty && _mealLogs[type]!.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14, horizontal: 28),
              child: Center(child: Text('No items added yet', style: TextStyle(color: Colors.grey, fontSize: 13))),
            )
          else ...[
            ...items.map((item) => _foodTile(item, type, label)),
            ..._mealLogs[type]!.map((m) => _mealTile(m, type)),
          ],
        ],
        const SizedBox(height: 10),
      ],
    );
  }

  void _deleteMeal(_LoggedMeal entry, MealType type) async {
    setState(() => _mealLogs[type]!.remove(entry));
    try {
      await _logService.deleteLoggedMeal(date: _date, logMealId: entry.logId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Delete failed: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ));
        setState(() => _mealLogs[type]!.add(entry));
      }
    }
  }

  void _editMeal(_LoggedMeal entry, MealType type) async {
    final ctrl = TextEditingController(text: entry.portionMultiplier.toString());
    final newMultiplier = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(entry.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Portion multiplier (e.g. 1.0 = 1 serving)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text);
              if (v != null && v > 0) Navigator.pop(ctx, v);
            },
            child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF2DC5A2))),
          ),
        ],
      ),
    );
    if (newMultiplier == null) return;

    final old = entry.portionMultiplier;
    setState(() => entry.portionMultiplier = newMultiplier);
    try {
      await _logService.updateLoggedMeal(
        date: _date,
        logMealId: entry.logId,
        mealType: entry.mealType,
        portionMultiplier: newMultiplier,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Update failed: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ));
        setState(() => entry.portionMultiplier = old);
      }
    }
  }

  void _deleteItem(FoodItem item, MealType type) async {
    setState(() => _mealItems[type]!.remove(item));
    if (item.logId != null) {
      try {
        await _logService.deleteLoggedIngredient(date: _date, logIngredientId: item.logId!);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Delete failed: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: Colors.red,
          ));
          // Restore item on failure
          setState(() => _mealItems[type]!.add(item));
        }
      }
    }
  }

  void _openIngredientDetail(FoodItem item, MealType type, String mealLabel) {
    detail.FoodDetailSheet.show(
      context: context,
      item: item,
      mealName: mealLabel,
      accentColor: const Color(0xFF2DC5A2),
      onSaveToMeal: (updatedItem, newQty) async {
        updatedItem.logId = item.logId;
        final oldQty = item.quantity;
        setState(() {
          item.quantity = newQty;
          updatedItem.quantity = newQty;
          final idx = _mealItems[type]!.indexWhere((f) => f.id == item.id);
          if (idx != -1) _mealItems[type]![idx] = updatedItem;
        });
        if (item.logId != null) {
          try {
            await _logService.updateLoggedIngredient(
              date: _date,
              logIngredientId: item.logId!,
              quantity: newQty,
              unit: updatedItem.unit,
            );
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text('Update failed: ${e.toString().replaceAll('Exception: ', '')}'),
                backgroundColor: Colors.red,
              ));
              setState(() => item.quantity = oldQty);
            }
          }
        }
      },
    );
  }

  Widget _mealTile(_LoggedMeal entry, MealType type) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFECF2EC)),
        ),
        child: Row(
          children: [
            const Icon(Icons.restaurant_menu_outlined, size: 16, color: Color(0xFF8E24AA)),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: () => _editMeal(entry, type),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.name, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
                    Text('×${entry.portionMultiplier}  •  ${entry.kcal.toInt()} kcal',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey)),
                  ],
                ),
              ),
            ),
            GestureDetector(
              onTap: () => _editMeal(entry, type),
              child: const Icon(Icons.edit_outlined, color: Color(0xFF2DC5A2), size: 18),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () => _deleteMeal(entry, type),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: const Icon(Icons.delete_outline, color: Colors.red, size: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _foodTile(FoodItem item, MealType type, String mealLabel) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      child: GestureDetector(
        onTap: () => _openIngredientDetail(item, type, mealLabel),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFECF2EC))),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
                    Text('${item.quantity.toInt()} ${item.unit}  •  ${item.scaledKcal(item.quantity).toInt()} kcal',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey)),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => _deleteItem(item, type),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), shape: BoxShape.circle),
                  child: const Icon(Icons.delete_outline, color: Colors.red, size: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MacroMiniCard extends StatelessWidget {
  final String label; final double value, goal; final Color barColor, trackColor, labelColor;
  const MacroMiniCard({super.key, required this.label, required this.value, required this.goal, required this.barColor, required this.trackColor, required this.labelColor});
  @override
  Widget build(BuildContext context) {
    final pct = goal > 0 ? (value / goal).clamp(0.0, 1.0) : 0.0;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFECF2EC))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: labelColor)),
          const SizedBox(height: 6),
          ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: pct, minHeight: 6, backgroundColor: trackColor, valueColor: AlwaysStoppedAnimation<Color>(barColor))),
          const SizedBox(height: 5),
          Text('${value.round()}g', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.grey)),
        ],
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double progress;
  _GaugePainter({required this.progress});
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height - 10.0, radius = size.width / 2 - 14;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: radius);
    canvas.drawArc(rect, math.pi, math.pi, false, Paint()..color = const Color(0xFFEEF2EE)..strokeWidth = 14..style = PaintingStyle.stroke..strokeCap = StrokeCap.round);
    if (progress > 0) canvas.drawArc(rect, math.pi, math.pi * progress, false, Paint()..shader = const SweepGradient(startAngle: math.pi, endAngle: 2 * math.pi, colors: [Color(0xFF66BB6A), Color(0xFF7E57C2)]).createShader(rect)..strokeWidth = 14..style = PaintingStyle.stroke..strokeCap = StrokeCap.round);
  }
  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}

// ── Animated water card ───────────────────────────────────────────

class _AnimatedWaterCard extends StatefulWidget {
  final int waterMl;
  final int goalMl;
  final int cupSizeMl;
  final VoidCallback onTap;
  final VoidCallback onAddCup;

  const _AnimatedWaterCard({
    required this.waterMl,
    required this.goalMl,
    required this.cupSizeMl,
    required this.onTap,
    required this.onAddCup,
  });

  @override
  State<_AnimatedWaterCard> createState() => _AnimatedWaterCardState();
}

class _AnimatedWaterCardState extends State<_AnimatedWaterCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress =
        (widget.goalMl > 0 ? widget.waterMl / widget.goalMl : 0.0)
            .clamp(0.0, 1.0);

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE8EDE8)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              // Animated wave background — fills from bottom based on progress
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _ctrl,
                  builder: (context, child) => CustomPaint(
                    painter: _WaveFillPainter(
                      progress: progress,
                      phase: _ctrl.value,
                    ),
                  ),
                ),
              ),
              // Content sits on top of the wave
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Water',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1A1A1A))),
                        const Text('More >',
                            style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF1A7AC4),
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              RichText(
                                text: TextSpan(children: [
                                  TextSpan(
                                    text: '${widget.waterMl}',
                                    style: const TextStyle(
                                        fontSize: 38,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF1A1A1A)),
                                  ),
                                  const TextSpan(
                                    text: 'ml',
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF1A1A1A)),
                                  ),
                                ]),
                              ),
                              Text('Goal ${widget.goalMl}ml',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey,
                                      fontWeight: FontWeight.w500)),
                              const SizedBox(height: 6),
                              Text('1 cup = ${widget.cupSizeMl}ml',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: widget.onAddCup,
                          child: Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              Image.asset(
                                'assets/images/water.png',
                                width: 56,
                                height: 68,
                              ),
                              Container(
                                width: 20,
                                height: 20,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF1A7AC4),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.add,
                                    color: Colors.white, size: 14),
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

// ── Body measurements card ────────────────────────────────────────

class _BodyCard extends StatelessWidget {
  final double weightKg;
  final double heightCm;
  final double waistCm;
  final VoidCallback onTap;

  const _BodyCard({
    required this.weightKg,
    required this.heightCm,
    required this.waistCm,
    required this.onTap,
  });

  static const _purple      = Color(0xFF1A7AC4);
  static const _lightPurple = Color(0xFFE3F2FD);

  String _fmt(double v, String unit) =>
      v > 0 ? '${v.toStringAsFixed(1)} $unit' : '—';

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE8EDE8)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Body',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A1A))),
                const Text('More >',
                    style: TextStyle(
                        fontSize: 13,
                        color: _purple,
                        fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RichText(
                        text: TextSpan(children: [
                          TextSpan(
                            text: weightKg > 0
                                ? weightKg.toStringAsFixed(1)
                                : '—',
                            style: const TextStyle(
                                fontSize: 38,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1A1A1A)),
                          ),
                          if (weightKg > 0)
                            const TextSpan(
                              text: 'kg',
                              style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1A1A1A)),
                            ),
                        ]),
                      ),
                      const Text('Weight',
                          style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey,
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
                Row(
                  children: [
                    _statChip(Icons.height, _fmt(heightCm, 'cm'), 'Height'),
                    const SizedBox(width: 8),
                    _statChip(
                        Icons.straighten, _fmt(waistCm, 'cm'), 'Waist'),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statChip(IconData icon, String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _lightPurple,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, size: 16, color: _purple),
          const SizedBox(height: 3),
          Text(value,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A1A))),
          Text(label,
              style: const TextStyle(
                  fontSize: 10,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _WaveFillPainter extends CustomPainter {
  final double progress; // 0.0–1.0: how full the "glass" is
  final double phase;    // 0.0–1.0: animation tick drives horizontal shift

  const _WaveFillPainter({required this.progress, required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final waterTop = size.height * (1.0 - progress);
    const amp = 5.0; // wave amplitude in px

    void drawLayer(Color color, double phaseOffset) {
      final paint = Paint()..color = color..style = PaintingStyle.fill;
      final path = Path();
      // Start left of the visible area so the wave edge is never visible
      path.moveTo(0, waterTop);
      for (double x = 0; x <= size.width; x += 2) {
        final y = waterTop +
            amp *
                math.sin((x / size.width + phase + phaseOffset) *
                    2 *
                    math.pi);
        path.lineTo(x, y);
      }
      path.lineTo(size.width, size.height);
      path.lineTo(0, size.height);
      path.close();
      canvas.drawPath(path, paint);
    }

    drawLayer(const Color(0xFFBBDEFB).withValues(alpha: 0.55), 0.0);
    drawLayer(const Color(0xFF90CAF9).withValues(alpha: 0.42), 0.5);
  }

  @override
  bool shouldRepaint(_WaveFillPainter old) =>
      old.progress != progress || old.phase != phase;
}

