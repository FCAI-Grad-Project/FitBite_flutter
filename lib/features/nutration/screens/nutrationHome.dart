import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/widgets/custom_bottom_nav.dart';
import '../../Log/screens/logFood.dart' as log_screen;
import '../../Log/screens/daily_log_screen.dart';
import '../../Log/models/food_item.dart';
import '../../Log/services/log_service.dart';
import '../../Log/services/ingredient_service.dart';
import '../models/nutrition_model.dart';
import 'water_screen.dart';
import 'body_measurements_screen.dart';
import 'edit_goal_screen.dart';
import 'date_picker_modal.dart';
import '../../profile/services/profile_service.dart';
import '../../profile/screens/user_profile_screen.dart';
import '../../recipes/screens/recipes_screen.dart';
import '../../auth/screens/login.dart';
import '../../auth/services/auth.dart';
import '../services/water_service.dart';
import '../services/body_service.dart';
import '../services/user_settings_service.dart';
import '../services/goals_service.dart';
import '../services/photo_log_service.dart';

class _LoggedMeal {
  final String logId;
  final String mealId;
  final String name;
  final double baseCalories;
  final double baseProtein;
  final double baseCarbs;
  final double baseFat;
  final String mealType;
  double portionMultiplier;

  _LoggedMeal({
    required this.logId,
    required this.mealId,
    required this.name,
    required this.baseCalories,
    required this.baseProtein,
    required this.baseCarbs,
    required this.baseFat,
    required this.mealType,
    required this.portionMultiplier,
  });

  double get kcal {
    final fromMacros = (baseProtein * 4 + baseCarbs * 4 + baseFat * 9) * portionMultiplier;
    return fromMacros > 0 ? fromMacros : baseCalories * portionMultiplier;
  }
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
  int _streakDays = 0;
  Set<int> _loggedWeekDays = {}; // weekday indices 0=Mon … 6=Sun that have logs this week

  String? _profileImageUrl;
  String _userName = '';

  final _goalsService  = GoalsService();
  final _photoService  = PhotoLogService();

  int _weekNumber(DateTime date) {
    final dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays + 1;
    return ((dayOfYear - date.weekday + 10) / 7).floor();
  }

  final _logService = LogService();
  final _waterService = WaterService();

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

  @override
  void initState() {
    super.initState();
    _loadLog();
    _loadWaterData();
    _loadSettings();
    _loadProfileData();
    _loadBodyData();
    _computeStreak();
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
      final results = await Future.wait([
        ProfileService().getMe(),
        _goalsService.getGoals(),
      ]);
      final profile = results[0] as dynamic;
      final goals   = results[1] as UserGoals?;
      if (!mounted) return;
      final w = profile.weight as double;
      final h = profile.height as double;
      final a = (profile.age as int).toDouble();
      final isMale = (profile.gender as String).toLowerCase() == 'male';
      final bmr = 10 * w + 6.25 * h - 5 * a + (isMale ? 5.0 : -161.0);
      double tdee = (bmr * _activityFactor(profile.activityLevel as String)).clamp(1200.0, 5000.0);
      final offset = goals?.calorieOffset ?? _progressPaceOffset(profile.progressPace as String);
      tdee = (tdee + offset).clamp(1200.0, 5000.0);
      setState(() {
        _profileImageUrl = profile.imageUrl as String?;
        _userName        = profile.name as String;
        if (_weightKg == 0) _weightKg = profile.weight as double;
        if (_heightCm == 0) _heightCm = profile.height as double;
        if (_waistCm  == 0) _waistCm  = profile.waistCm as double;
        _calGoal     = tdee.round();
        _proteinGoal = tdee * 0.30 / 4;
        _fatGoal     = tdee * 0.25 / 9;
        _carbGoal    = tdee * 0.45 / 4;
      });
    } catch (_) {
      if (mounted) setState(() { if (_calGoal == 0) _calGoal = 2000; });
    }
  }

  double _progressPaceOffset(String pace) {
    if (pace.toUpperCase().contains('LOSE')) return -400;
    if (pace.toUpperCase().contains('GAIN')) return 400;
    return 0;
  }

  Future<void> _computeStreak() async {
    try {
      final today = DateTime.now();
      final logs = await _logService.getLogs(
        startDate: today.subtract(const Duration(days: 60)),
        endDate: today,
        limit: 60,
      );
      final loggedDates = <String>{};
      for (final log in logs) {
        for (final key in ['date', 'log_date', 'recorded_at', 'created_at', 'day']) {
          final v = log[key]?.toString();
          if (v != null && v.length >= 10) {
            loggedDates.add(v.substring(0, 10));
            break;
          }
        }
      }
      // Consecutive streak
      int streak = 0;
      var check = today;
      while (true) {
        final s = '${check.year}-${check.month.toString().padLeft(2, '0')}-${check.day.toString().padLeft(2, '0')}';
        if (loggedDates.contains(s)) {
          streak++;
          check = check.subtract(const Duration(days: 1));
        } else {
          break;
        }
      }

      // Which days of the current week (Mon=0 … Sun=6) have logs
      final monday = today.subtract(Duration(days: today.weekday - 1));
      final weekLogged = <int>{};
      for (int i = 0; i < 7; i++) {
        final d = monday.add(Duration(days: i));
        final s = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
        if (loggedDates.contains(s)) weekLogged.add(i);
      }

      if (mounted) setState(() { _streakDays = streak; _loggedWeekDays = weekLogged; });
    } catch (_) {}
  }

  Future<void> _openPhotoLog() async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: Color(0xFF66BB6A)),
              title: const Text('Take Photo', style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: Color(0xFF66BB6A)),
              title: const Text('Choose from Gallery', style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final picked = await picker.pickImage(source: source, imageQuality: 80);
    if (picked == null || !mounted) return;
    final ok = await _photoService.uploadPhoto(_date, File(picked.path));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? 'Photo logged!' : 'Failed to upload photo.'),
        backgroundColor: ok ? const Color(0xFF66BB6A) : Colors.red,
        duration: const Duration(seconds: 2),
      ));
    }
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

  List<Map<String, dynamic>> _extractList(Map<String, dynamic> data, List<String> keys) {
    for (final k in keys) {
      final v = data[k];
      if (v is List) return v.cast<Map<String, dynamic>>();
    }
    return [];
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
        final mealType = _parseMealType((e['type'] ?? e['meal_type'] ?? e['mealType'] ?? 'BREAKFAST') as String);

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
      final rawMealLogs = _extractList(log, ['meal_logs', 'meals']);
      final allMealLogs = [...rawMealLogs, ...mealLogsData];
      final seenMealLogIds = <String>{};
      for (final e in allMealLogs) {
        final id = e['id']?.toString() ?? '';
        if (id.isNotEmpty && !seenMealLogIds.add(id)) continue;
        final meal = e['meal'] as Map<String, dynamic>? ?? {};
        final mealType = _parseMealType((e['type'] ?? e['meal_type'] ?? e['mealType'] ?? 'BREAKFAST') as String);
        newMealLogs[mealType]!.add(_LoggedMeal(
          logId:             id,
          mealId:            meal['id']?.toString() ?? '',
          name:              (meal['name'] ?? e['name'] ?? '') as String,
          baseCalories:      (meal['total_calories'] ?? meal['totalCalories'] ?? e['total_calories'] ?? 0).toDouble(),
          baseProtein:       (meal['protein_grams']  ?? meal['proteinGrams']  ?? 0).toDouble(),
          baseCarbs:         (meal['carb_grams']     ?? meal['carbGrams']     ?? 0).toDouble(),
          baseFat:           (meal['fat_grams']      ?? meal['fatGrams']      ?? 0).toDouble(),
          mealType:          (e['type'] ?? e['meal_type'] ?? e['mealType'] ?? 'BREAKFAST') as String,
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
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F5),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              _header(),
              const SizedBox(height: 14),
              _streakCard(),
              const SizedBox(height: 16),
              if (_logLoading)
                const LinearProgressIndicator(color: Color(0xFF66BB6A), backgroundColor: Color(0xFFE0F7F3)),
              _calorieCard(),
              const SizedBox(height: 16),
              _mealsSection(),
              const SizedBox(height: 16),
              _AnimatedWaterCard(
                waterMl: _waterMl,
                goalMl: _userSettings.waterGoalMl,
                cupSizeMl: _userSettings.cupSizeMl,
                onTap: _openWaterScreen,
                onAddCup: () => _addCupFromCard(),
              ),
              const SizedBox(height: 16),
              _goalProgressCard(),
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
        onPressed: _openPhotoLog,
        backgroundColor: const Color(0xFF66BB6A),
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

  Widget _header() {
    const dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final dayName = dayNames[_date.weekday - 1];
    final dateStr = '${_date.day}/${_date.month}/${_date.year}';
    final week = _weekNumber(_date);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Calendar icon — opens date picker modal
        GestureDetector(
          onTap: () => DatePickerModal.show(
            context,
            selectedDate: _date,
            onDateSelected: (d) {
              setState(() => _date = d);
              _loadLog();
              _loadWaterData();
              _loadBodyData();
            },
          ),
          child: Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF66BB6A)),
            ),
            child: const Icon(Icons.calendar_month_outlined, size: 20, color: Color(0xFF43A047)),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => _changeDate(-1),
                    child: const Icon(Icons.chevron_left, size: 20, color: Color(0xFF888888)),
                  ),
                  Flexible(
                    child: Text(
                      '$dayName, $dateStr',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A)),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _changeDate(1),
                    child: const Icon(Icons.chevron_right, size: 20, color: Color(0xFF888888)),
                  ),
                ],
              ),
              Text('Week $week',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF888888), fontWeight: FontWeight.w500)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Notification bell
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFE8EDE8)),
          ),
          child: const Icon(Icons.notifications_outlined, size: 22, color: Color(0xFF444444)),
        ),
        const SizedBox(width: 8),
        // Profile avatar with green border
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
            const PopupMenuItem(value: 'profile', child: Row(children: [
              Icon(Icons.person_outline, size: 18, color: Color(0xFF2E7D32)),
              SizedBox(width: 10), Text('Profile'),
            ])),
            const PopupMenuItem(value: 'logout', child: Row(children: [
              Icon(Icons.logout, size: 18, color: Colors.red),
              SizedBox(width: 10), Text('Logout', style: TextStyle(color: Colors.red)),
            ])),
          ],
          child: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF66BB6A), width: 2),
            ),
            child: ClipOval(
              child: _profileImageUrl != null
                  ? Image.network(_profileImageUrl!, fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _avatarFallback())
                  : _avatarFallback(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _avatarFallback() => Container(
        color: const Color(0xFFE8F5E9),
        child: Center(
          child: Text(
            _userName.isNotEmpty ? _userName[0].toUpperCase() : '?',
            style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF2E7D32), fontSize: 16),
          ),
        ),
      );

  Widget _calorieCard() {
    final calPct = _calGoal > 0 ? (_totalCal / _calGoal).clamp(0.0, 1.0) : 0.0;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8EDE8)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Calories',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EditGoalScreen(
                      onSaved: (_) => _loadProfileData(),
                    ),
                  ),
                ),
                child: const Row(children: [
                  Text('Edit Goal', style: TextStyle(fontSize: 12, color: Color(0xFF66BB6A), fontWeight: FontWeight.w600)),
                  SizedBox(width: 3),
                  Icon(Icons.edit_outlined, size: 13, color: Color(0xFF66BB6A)),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 110,
                height: 110,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(size: const Size(110, 110), painter: _DonutPainter(progress: calPct)),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$_totalCal',
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A))),
                        Text('/ $_calGoal kcal',
                            style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    _macroRow('Protein', _totalProtein, _proteinGoal, const Color(0xFF7E57C2)),
                    const SizedBox(height: 10),
                    _macroRow('Carbs', _totalCarb, _carbGoal, const Color(0xFFFFB300)),
                    const SizedBox(height: 10),
                    _macroRow('Fats', _totalFat, _fatGoal, const Color(0xFFFF8C42)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFF0F0F0)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.bar_chart_rounded, size: 14, color: Color(0xFF43A047)),
                    const SizedBox(width: 4),
                    Text(
                      '${(_calGoal - _totalCal).clamp(0, _calGoal)} kcal left',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF43A047)),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => DailyLogScreen(initialDate: _date)),
                ).then((_) => _loadLog()),
                child: const Row(
                  children: [
                    Text('See Nutrition',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF66BB6A))),
                    SizedBox(width: 2),
                    Icon(Icons.arrow_forward_ios_rounded, size: 11, color: Color(0xFF66BB6A)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macroRow(String label, double value, double goal, Color color) {
    final pct = goal > 0 ? (value / goal).clamp(0.0, 1.0) : 0.0;
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(label,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF444444))),
                  Text('${value.round()} / ${goal.round()}g',
                      style: const TextStyle(fontSize: 11, color: Colors.grey)),
                ],
              ),
              const SizedBox(height: 3),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 5,
                  backgroundColor: color.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _streakCard() {
    const dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Fire icon in white circle
          Container(
            width: 44, height: 44,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: const Center(
              child: Icon(Icons.local_fire_department, size: 24, color: Color(0xFF66BB6A)),
            ),
          ),
          const SizedBox(width: 10),
          // Streak text — flex 2
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$_streakDays Day Streak',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF2E7D32)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                const Text(
                  "You're doing amazing!",
                  style: TextStyle(fontSize: 11, color: Color(0xFF66BB6A)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Day indicators — flex 3, each item sized to 1/7 of available width
          Expanded(
            flex: 3,
            child: LayoutBuilder(
              builder: (_, constraints) {
                final slot = constraints.maxWidth / 7;
                final circleSize = (slot * 0.72).clamp(18.0, 30.0);
                final iconSize = circleSize * 0.54;
                return Row(
                  children: List.generate(7, (i) {
                    final hasLog = _loggedWeekDays.contains(i);
                    return SizedBox(
                      width: slot,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: circleSize, height: circleSize,
                            decoration: BoxDecoration(
                              color: hasLog ? const Color(0xFF66BB6A) : const Color(0xFFBDBDBD),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: hasLog
                                  ? Icon(Icons.check, size: iconSize, color: Colors.white)
                                  : Icon(Icons.local_fire_department, size: iconSize, color: Colors.white),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            dayLabels[i],
                            style: const TextStyle(fontSize: 9, color: Color(0xFF888888), fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _mealsSection() {
    const mealDefs = [
      (MealType.breakfast, 'Breakfast', '🌅', Color(0xFFFF8F00)),
      (MealType.lunch,     'Lunch',     '☀️', Color(0xFF43A047)),
      (MealType.dinner,    'Dinner',    '🌙', Color(0xFF1565C0)),
      (MealType.snacks,    'Snacks',    '🍎', Color(0xFFE91E63)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("Today's Meals",
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
            GestureDetector(
              onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => DailyLogScreen(initialDate: _date)),
              ).then((_) => _loadLog()),
              child: const Row(children: [
                Text('View Details', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF66BB6A))),
                SizedBox(width: 2),
                Icon(Icons.arrow_forward_ios_rounded, size: 11, color: Color(0xFF66BB6A)),
              ]),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 130,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: mealDefs.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final (type, label, emoji, color) = mealDefs[i];
              final kcal = _mealItems[type]!
                      .fold<int>(0, (s, f) => s + f.scaledKcal(f.quantity).toInt()) +
                  _mealLogs[type]!.fold<int>(0, (s, m) => s + m.kcal.toInt());
              return _mealCard(type, label, emoji, kcal, color);
            },
          ),
        ),
      ],
    );
  }

  Widget _mealCard(MealType type, String label, String emoji, int kcal, Color color) {
    return Container(
      width: 110,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.75), color],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(emoji, style: const TextStyle(fontSize: 26)),
                const Spacer(),
                Text(label,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white)),
                Text('$kcal kcal',
                    style: const TextStyle(fontSize: 11, color: Colors.white70)),
              ],
            ),
          ),
          Positioned(
            top: 8, right: 8,
            child: GestureDetector(
              onTap: () => _navigateToAddFood(type, label, emoji),
              child: Container(
                width: 24, height: 24,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Icon(Icons.add, size: 16, color: color),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _goalProgressCard() {
    final calPct = _calGoal > 0 ? (_totalCal / _calGoal).clamp(0.0, 1.0) : 0.0;
    final pctInt = (calPct * 100).round();
    final message = pctInt == 0
        ? "Let's start logging!"
        : pctInt < 50
            ? 'Keep going!'
            : pctInt < 85
                ? "You're so on track!"
                : pctInt < 100
                    ? 'Almost there!'
                    : 'Goal reached!';

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8EDE8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Goal Progress',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
              GestureDetector(
                onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => DailyLogScreen(initialDate: _date)),
                ).then((_) => _loadLog()),
                child: const Row(children: [
                  Text('View Progress',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF66BB6A))),
                  SizedBox(width: 2),
                  Icon(Icons.arrow_forward_ios_rounded, size: 11, color: Color(0xFF66BB6A)),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$pctInt%',
                      style: const TextStyle(
                          fontSize: 40, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A), height: 1.0)),
                  Text(message, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
                ],
              ),
              const Spacer(),
              SizedBox(
                width: 100, height: 48,
                child: CustomPaint(painter: _SparklinePainter(progress: calPct)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFF0F0F0)),
          const SizedBox(height: 14),
          const Text('Current Weight',
              style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: _openBodyScreen,
                child: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFE0E0E0)),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.remove, size: 20, color: Color(0xFF1A1A1A)),
                ),
              ),
              const SizedBox(width: 20),
              GestureDetector(
                onTap: _openBodyScreen,
                child: Column(
                  children: [
                    Text(
                      _weightKg > 0 ? _weightKg.toStringAsFixed(1) : '—',
                      style: const TextStyle(
                          fontSize: 32, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A), height: 1.0),
                    ),
                    if (_weightKg > 0)
                      const Text('kg', style: TextStyle(fontSize: 14, color: Colors.grey)),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              GestureDetector(
                onTap: _openBodyScreen,
                child: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFE0E0E0)),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add, size: 20, color: Color(0xFF1A1A1A)),
                ),
              ),
            ],
          ),
        ],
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

class _DonutPainter extends CustomPainter {
  final double progress;
  const _DonutPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2;
    final radius = math.min(size.width, size.height) / 2 - 10;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: radius);

    canvas.drawArc(
      rect, -math.pi / 2, 2 * math.pi, false,
      Paint()
        ..color = const Color(0xFFF0F4F0)
        ..strokeWidth = 11
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    if (progress > 0) {
      canvas.drawArc(
        rect, -math.pi / 2, 2 * math.pi * progress.clamp(0.0, 1.0), false,
        Paint()
          ..color = const Color(0xFF66BB6A)
          ..strokeWidth = 11
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.progress != progress;
}

class _SparklinePainter extends CustomPainter {
  final double progress;
  const _SparklinePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final pts = [
      Offset(0,                  size.height * 0.85),
      Offset(size.width * 0.2,  size.height * 0.70),
      Offset(size.width * 0.4,  size.height * 0.55),
      Offset(size.width * 0.6,  size.height * (0.50 - progress * 0.15)),
      Offset(size.width * 0.8,  size.height * (0.35 - progress * 0.10)),
      Offset(size.width,         size.height * (0.20 + (1 - progress) * 0.30)),
    ];

    final path = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (int i = 1; i < pts.length; i++) {
      final mid = Offset((pts[i - 1].dx + pts[i].dx) / 2, (pts[i - 1].dy + pts[i].dy) / 2);
      path.quadraticBezierTo(pts[i - 1].dx, pts[i - 1].dy, mid.dx, mid.dy);
    }
    path.lineTo(pts.last.dx, pts.last.dy);

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF66BB6A)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SparklinePainter old) => old.progress != progress;
}

