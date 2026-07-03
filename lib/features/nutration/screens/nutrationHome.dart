import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/widgets/custom_bottom_nav.dart';
import '../../Log/screens/logFood.dart' as log_screen;
import '../../Log/screens/daily_log_screen.dart';
import '../../Log/models/food_item.dart';
import '../../Log/services/log_service.dart';
import '../../Log/services/ingredient_service.dart';
import '../../Log/services/meal_service.dart';
import '../models/nutrition_model.dart';
import 'water_screen.dart';
import 'see_nutrition_screen.dart';
import 'meal_detail_screen.dart';
import 'edit_goal_screen.dart';
import 'date_picker_modal.dart';
import '../../setup/service/profile_service.dart';
import '../../profile/screens/profile_screen.dart' deferred as profile_screen;
import '../../recipes/screens/recipes_screen.dart' deferred as recipes_screen;
import '../../meal_plan/screens/meal_plan_screen.dart' deferred as meal_plan_screen;
import '../../chat/screens/chat_screen.dart' deferred as chat_screen;
import '../../chat/cubits/chat_sessions_cubit.dart' deferred as chat_sessions;
import '../../chat/cubits/conversation_cubit.dart' deferred as chat_conv;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../services/water_service.dart';
import '../services/body_service.dart';
import '../services/user_settings_service.dart';
import '../services/goals_service.dart';
import '../../progress/screens/progress_screen.dart';
import '../../scan/screens/scan_food_screen.dart';
import '../../../core/services/dashboard_preload_cache.dart';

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
  bool _isScanMenuOpen = false;

  int _waterMl = 0;
  UserSettings _userSettings = UserSettings.defaults;
  final _settingsService = UserSettingsService();

  double _weightKg = 0;
  double _heightCm = 0;
  double _waistCm  = 0;
  String? _bodyLogId;
  double _startWeightKg  = 0;
  double _targetWeightKg = 0;
  String _goalType = 'MAINTAIN';
  int _streakDays = 0;
  Set<int> _loggedWeekDays = {}; // weekday indices 0=Mon … 6=Sun that have logs this week
  int _bestStreak = 0;
  int _totalLoggedDays = 0;
  double _consistencyRate = 0.0;
  Set<String> _allLoggedDates = {};

  String? _profileImageUrl;
  String _userName = '';
  Timer? _weightDebounce;

  final _goalsService  = GoalsService();

  String _streakMotivation() {
    if (_streakDays == 0) return 'Log today to start your streak!';
    if (_streakDays == 1) return 'Great start, keep going!';
    if (_streakDays < 4) return "You're building momentum!";
    if (_streakDays < 7) return "You're on a roll!";
    if (_streakDays < 14) return "You're doing amazing!";
    return 'Unstoppable! Keep it up!';
  }

  String _streakHistoryMessage() {
    if (_consistencyRate >= 80) return 'Keep going! Consistency is the key to success.';
    if (_consistencyRate >= 50) return 'Good progress! Keep building your habit.';
    return 'Start logging daily to build your streak!';
  }

  Widget _streakStatCard({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF1B1B1B))),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF888888)), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  void _showStreakOverlay() {
    const green = Color(0xFF8BC53F);
    const darkGreen = Color(0xFF8BC53F);
    const dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final today = DateTime.now();

    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    const Icon(Icons.access_time_outlined, color: green, size: 22),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Your Streak Progress',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1B1B1B)),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: const Icon(Icons.close, color: Color(0xFF888888), size: 22),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Streak banner
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(color: const Color(0xFFF3FFE4), borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    children: [
                      // Row 1: icon + text
                      Row(
                        children: [
                          Container(
                            width: 48, height: 48,
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                            child: const Center(child: Icon(Icons.local_fire_department, size: 28, color: green)),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$_streakDays Day Streak',
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: darkGreen),
                                ),
                                const SizedBox(height: 3),
                                Text(_streakMotivation(), style: const TextStyle(fontSize: 12, color: green)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Row 2: day indicators full width
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: List.generate(7, (i) {
                          final hasLog = _loggedWeekDays.contains(i);
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 30, height: 30,
                                decoration: BoxDecoration(
                                  color: hasLog ? green : const Color(0xFFBDBDBD),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: hasLog
                                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                                      : const Icon(Icons.local_fire_department, size: 16, color: Colors.white),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(dayLabels[i],
                                style: const TextStyle(fontSize: 10, color: Color(0xFF888888), fontWeight: FontWeight.w600)),
                            ],
                          );
                        }),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Stats grid
                Row(
                  children: [
                    Expanded(child: _streakStatCard(
                      icon: Icons.local_fire_department,
                      iconColor: green,
                      value: '$_streakDays',
                      label: 'Current streak\ndays',
                    )),
                    const SizedBox(width: 10),
                    Expanded(child: _streakStatCard(
                      icon: Icons.military_tech,
                      iconColor: const Color(0xFFFFA000),
                      value: '$_bestStreak',
                      label: 'Best streak\ndays',
                    )),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _streakStatCard(
                      icon: Icons.calendar_month_outlined,
                      iconColor: const Color(0xFF1976D2),
                      value: '$_totalLoggedDays',
                      label: 'Total streak\ntracked',
                    )),
                    const SizedBox(width: 10),
                    Expanded(child: _streakStatCard(
                      icon: Icons.emoji_events,
                      iconColor: const Color(0xFF7B1FA2),
                      value: '${_consistencyRate.round()}%',
                      label: 'Consistency\nrate',
                    )),
                  ],
                ),
                const SizedBox(height: 20),

                // Streak History
                const Text('Streak History',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF1B1B1B))),
                const SizedBox(height: 4),
                Text(_streakHistoryMessage(), style: const TextStyle(fontSize: 12, color: green)),
                const SizedBox(height: 12),

                // History dots: Monday → Sunday of the current week (same window as the day indicators above)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(7, (i) {
                    final monday = today.subtract(Duration(days: today.weekday - 1));
                    final d = monday.add(Duration(days: i));
                    final s = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
                    final isToday = d.year == today.year && d.month == today.month && d.day == today.day;
                    final isFuture = d.isAfter(today);
                    final isLogged = _allLoggedDates.contains(s);
                    return Column(
                      children: [
                        Container(
                          width: 28, height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: (!isFuture && isLogged) ? green : Colors.transparent,
                            border: Border.all(
                              color: isToday ? green : (isFuture ? const Color(0xFFDDDDDD) : (isLogged ? green : const Color(0xFFCCCCCC))),
                              width: 2,
                            ),
                          ),
                          child: (!isFuture && isLogged)
                              ? const Icon(Icons.check, size: 14, color: Colors.white)
                              : null,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${d.day}/${d.month}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: isToday ? FontWeight.w800 : FontWeight.normal,
                            color: isToday ? const Color(0xFF1B1B1B) : const Color(0xFF888888),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }

  final _logService = LogService();
  final _mealService = MealService();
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
    _loadProfileData(); // also loads body data for today
    _computeStreak();
  }

  Future<void> _loadSettings() async {
    final settings = DashboardPreloadCache.takeSettings() ??
        await _settingsService.getSettings();
    if (mounted) setState(() => _userSettings = settings);
  }

  Future<void> _loadWaterData() async {
    final waterMl = DashboardPreloadCache.takeWater(_date) ??
        await _waterService.getWaterForDate(_date);
    if (mounted) setState(() => _waterMl = waterMl);
  }


  Future<void> _loadProfileData() async {
    try {
      dynamic profile;
      UserGoals? goals;
      BodyLogEntry? bodyEntry;

      final cached = DashboardPreloadCache.takeProfileBundle(_date);
      if (cached != null) {
        profile = cached.$1;
        goals = cached.$2;
        bodyEntry = cached.$3;
      } else {
        final results = await Future.wait([
          ProfileService().getMe(),
          _goalsService.getGoals(),
          BodyService().getBodyForDate(_date),
        ]);
        profile = results[0] as dynamic;
        goals = results[1] as UserGoals?;
        bodyEntry = results[2] as BodyLogEntry?;
      }
      if (!mounted) return;

      // Prefer goals-API targets; fall back to tdee_estimate ± offset; then 2000
      int    calGoal  = goals?.calorieGoal ?? 0;
      double protGoal = goals?.proteinGoal ?? 0;
      double fatGoal  = goals?.fatGoal     ?? 0;
      double carbGoal = goals?.carbGoal    ?? 0;

      if (calGoal == 0 && (goals?.tdeeEstimate ?? 0) > 0) {
        final offset = _goalTypeOffset(goals!.goalType);
        calGoal = (goals.tdeeEstimate! + offset).clamp(1200.0, 5000.0).round();
      }
      if (calGoal == 0 && bodyEntry != null && bodyEntry.tdee > 0) {
        final offset = _goalTypeOffset(goals?.goalType ?? 'MAINTAIN');
        calGoal = (bodyEntry.tdee + offset).clamp(1200.0, 5000.0).round();
      }
      if (calGoal == 0) calGoal = 2000;
      if (protGoal == 0) protGoal = calGoal * 0.30 / 4;
      if (fatGoal  == 0) fatGoal  = calGoal * 0.25 / 9;
      if (carbGoal == 0) carbGoal = calGoal * 0.45 / 4;

      setState(() {
        _profileImageUrl = profile.imageUrl as String?;
        _userName        = profile.name as String;
        if (_weightKg == 0)      _weightKg      = profile.weight as double;
        // start_weight from goals API is the canonical baseline
        if (_startWeightKg == 0) _startWeightKg = goals?.startWeight ?? (profile.weight as double);
        if (_heightCm == 0)      _heightCm      = profile.height as double;
        if (_waistCm  == 0)      _waistCm       = profile.waistCm as double;
        if (bodyEntry != null) {
          _weightKg  = bodyEntry.weightKg;
          _heightCm  = bodyEntry.heightCm;
          _waistCm   = bodyEntry.waistCm;
          _bodyLogId = bodyEntry.id;
        }
        if (goals != null) {
          _goalType       = goals.goalType;
          _targetWeightKg = goals.targetWeight ?? 0;
        }
        _calGoal     = calGoal;
        _proteinGoal = protGoal;
        _fatGoal     = fatGoal;
        _carbGoal    = carbGoal;
      });
    } catch (_) {
      if (mounted) setState(() { if (_calGoal == 0) _calGoal = 2000; });
    }
  }

  double _goalTypeOffset(String goalType) {
    switch (goalType.toUpperCase()) {
      case 'LOSE_WEIGHT': return -400;
      case 'GAIN_MUSCLE':
      case 'GAIN_WEIGHT':  return 400;
      default:             return 0;
    }
  }

  Future<void> _computeStreak() async {
    try {
      final today = DateTime.now();
      final logs = await _logService.getLogs(
        startDate: today.subtract(const Duration(days: 60)),
        endDate: today,
        limit: 60,
      );
      String fmtDate(DateTime d) =>
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

      final loggedDates = <String>{};
      for (final log in logs) {
        // Only count days with actual food logged
        final mealLogs = log['meal_logs'] ?? log['meals'];
        final ingLogs  = log['ingredient_logs'] ?? log['ingredients'];
        final hasMeals       = mealLogs is List && mealLogs.isNotEmpty;
        final hasIngredients = ingLogs  is List && ingLogs.isNotEmpty;
        final totalCal  = log['total_calories'] ?? log['calories'] ?? log['totalCalories'];
        final hasCalories = totalCal is num && totalCal > 0;
        final mealCount = log['meal_count'] ?? log['mealCount'];
        final ingCount  = log['ingredient_count'] ?? log['ingredientCount'];
        final hasCounts = (mealCount is num && mealCount > 0) || (ingCount is num && ingCount > 0);
        // If the API included food-related fields we can verify emptiness; skip empty logs
        final canVerify = mealLogs is List || ingLogs is List || totalCal != null || mealCount != null;
        if (canVerify && !hasMeals && !hasIngredients && !hasCalories && !hasCounts) continue;

        // Prefer explicit date fields; fall back to created_at only as last resort
        String? dateStr;
        for (final key in ['date', 'log_date', 'recorded_at', 'day']) {
          final v = log[key]?.toString();
          if (v != null && v.length >= 10) { dateStr = v.substring(0, 10); break; }
        }
        if (dateStr == null) {
          final raw = log['created_at']?.toString() ?? log['updatedAt']?.toString();
          if (raw != null) {
            try { dateStr = fmtDate(DateTime.parse(raw).toLocal()); } catch (_) {}
          }
        }
        if (dateStr != null) loggedDates.add(dateStr);
      }
      // Consecutive streak — not logging today is not a miss, only past days count
      int streak = 0;
      final todayStr = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
      var check = loggedDates.contains(todayStr) ? today : today.subtract(const Duration(days: 1));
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

      // Best streak in the 60-day window
      int best = 0, run = 0;
      for (int i = 60; i >= 0; i--) {
        final d = today.subtract(Duration(days: i));
        final s = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
        if (loggedDates.contains(s)) {
          run++;
          if (run > best) best = run;
        } else {
          run = 0;
        }
      }

      if (mounted) {
        setState(() {
          _streakDays = streak;
          _loggedWeekDays = weekLogged;
          _bestStreak = best;
          _totalLoggedDays = loggedDates.length;
          _consistencyRate = weekLogged.length / 7 * 100;
          _allLoggedDates = loggedDates;
        });
      }
    } catch (_) {}
  }

  void _toggleScanMenu() {
    setState(() => _isScanMenuOpen = !_isScanMenuOpen);
  }

  void _closeScanMenu() {
    if (_isScanMenuOpen) setState(() => _isScanMenuOpen = false);
  }

  void _onFoodLogTap() {
    _closeScanMenu();
    final hour = DateTime.now().hour;
    MealType type;
    String label, emoji;
    if (hour >= 5 && hour < 11) {
      type = MealType.breakfast; label = 'Breakfast'; emoji = '🌅';
    } else if (hour >= 11 && hour < 16) {
      type = MealType.lunch; label = 'Lunch'; emoji = '☀️';
    } else if (hour >= 16 && hour < 21) {
      type = MealType.dinner; label = 'Dinner'; emoji = '🌙';
    } else {
      type = MealType.snacks; label = 'Snacks'; emoji = '🍎';
    }
    _navigateToAddFood(type, label, emoji);
  }

  Future<void> _onScanFoodTap() async {
    _closeScanMenu();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScanFoodScreen()),
    );
    if (mounted) _loadLog();
  }

  Widget _scanMenuOption({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: 30),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1B1B1B)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scanMenuOverlay() {
    return IgnorePointer(
      ignoring: !_isScanMenuOpen,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
        opacity: _isScanMenuOpen ? 1 : 0,
        child: GestureDetector(
          onTap: _closeScanMenu,
          behavior: HitTestBehavior.opaque,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              color: Colors.black.withValues(alpha: 0.18),
              alignment: Alignment.bottomCenter,
              padding: const EdgeInsets.only(bottom: 130),
              child: AnimatedScale(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutBack,
                scale: _isScanMenuOpen ? 1 : 0.85,
                child: GestureDetector(
                  onTap: () {},
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        Expanded(
                          child: _scanMenuOption(
                            icon: Icons.restaurant_menu_rounded,
                            iconColor: const Color(0xFF4A90D9),
                            iconBg: const Color(0xFFE3F0FB),
                            label: 'Food log',
                            onTap: _onFoodLogTap,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _scanMenuOption(
                            icon: Icons.camera_alt_rounded,
                            iconColor: const Color(0xFF2BB6C4),
                            iconBg: const Color(0xFFDCF6F4),
                            label: 'Scan food',
                            onTap: _onScanFoodTap,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _loadBodyData() async {
    try {
      final entry = await BodyService().getBodyForDate(_date);
      if (mounted && entry != null) {
        setState(() {
          _weightKg  = entry.weightKg;
          _heightCm  = entry.heightCm;
          _waistCm   = entry.waistCm;
          _bodyLogId = entry.id;
        });
      }
    } catch (_) {}
  }

  void _adjustWeight(double delta) {
    final newWeight = double.parse((_weightKg + delta).toStringAsFixed(1));
    if (newWeight <= 0) return;
    setState(() => _weightKg = newWeight);
    _weightDebounce?.cancel();
    _weightDebounce = Timer(const Duration(milliseconds: 600), () async {
      if (!mounted) return;
      if (_heightCm <= 0 || _waistCm <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Complete your measurements in Body Measurements first'),
            backgroundColor: Color(0xFF8BC53F),
          ),
        );
        return;
      }
      try {
        final saved = await BodyService().saveBodyLog(
          _date, _weightKg, _heightCm, _waistCm,
          existingId: _bodyLogId,
        );
        if (saved != null && mounted) _bodyLogId = saved.id;
      } catch (_) {}
      // Do NOT call _loadBodyData() — it would overwrite the user's local change
      // with whatever the backend currently has, making buttons appear broken.
    });
  }

  Future<void> _openBodyScreen() async {
    if (_weightDebounce?.isActive == true) {
      _weightDebounce!.cancel();
      if (_heightCm > 0 && _waistCm > 0) {
        final saved = await BodyService().saveBodyLog(
          _date, _weightKg, _heightCm, _waistCm,
          existingId: _bodyLogId,
        );
        if (saved != null) _bodyLogId = saved.id;
        await _loadBodyData();
      }
    }
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewProgressPage(
          currentWeight: _weightKg,
          startWeight:   _startWeightKg,
          targetWeight:  _targetWeightKg,
          goalType:      _goalType,
          heightCm:      _heightCm,
          waistCm:       _waistCm,
        ),
      ),
    );
    if (mounted) {
      await Future.wait([_loadBodyData(), _loadProfileData()]);
    }
  }


  Future<void> _addCup() async {
    final added = _userSettings.cupSizeMl;
    setState(() => _waterMl += added);
    await _waterService.addWater(_date, added);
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
      final log = DashboardPreloadCache.takeLog(_date) ??
          await _logService.getLogByDate(_date);

      final newMealItems = {
        MealType.breakfast: <FoodItem>[],
        MealType.lunch:     <FoodItem>[],
        MealType.dinner:    <FoodItem>[],
        MealType.snacks:    <FoodItem>[],
      };

      // Parse ingredient logs
      final rawIng = log['ingredient_logs'] ?? log['ingredientLogs'] ?? log['log_ingredients'] ?? log['ingredients'] ?? log['history'];
      final rawIngredients = rawIng is List ? rawIng : <dynamic>[];

      for (final entry in rawIngredients) {
        final e = entry as Map<String, dynamic>;

        final rawIng       = e['ingredient'];
        final ing          = rawIng is Map ? Map<String, dynamic>.from(rawIng) : <String, dynamic>{};
        final logId        = e['id']?.toString();
        final ingredientId = ing['id']?.toString() ?? e['ingredient_id']?.toString() ?? e['ingredientId']?.toString() ?? '';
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
      final allMealLogs = _extractList(log, ['meal_logs', 'meals']);
      final seenMealLogIds = <String>{};
      for (final e in allMealLogs) {
        final id = e['id']?.toString() ?? '';
        if (id.isNotEmpty && !seenMealLogIds.add(id)) continue;
        final meal = e['meal'] as Map<String, dynamic>? ?? {};
        final mealType = _parseMealType((e['type'] ?? e['meal_type'] ?? e['mealType'] ?? 'BREAKFAST') as String);
        final mealId   = meal['id']?.toString() ?? e['meal_id']?.toString() ?? '';
        String name    = (meal['name'] ?? e['name'] ?? '') as String;
        double baseCalories = (meal['total_calories'] ?? meal['totalCalories'] ?? e['total_calories'] ?? e['calories'] ?? 0).toDouble();
        double baseProtein  = (meal['protein_grams']  ?? meal['proteinGrams']  ?? e['protein_grams']  ?? 0).toDouble();
        double baseCarbs    = (meal['carb_grams']     ?? meal['carbGrams']     ?? e['carb_grams']     ?? 0).toDouble();
        double baseFat      = (meal['fat_grams']      ?? meal['fatGrams']      ?? e['fat_grams']      ?? 0).toDouble();

        // API log response often omits meal macros — fetch full meal details if needed
        final computedKcal = baseProtein * 4 + baseCarbs * 4 + baseFat * 9;
        if (computedKcal == 0 && baseCalories == 0 && mealId.isNotEmpty) {
          try {
            final fullMeal = await _mealService.getMealById(mealId);
            if (name.isEmpty) name = fullMeal.name;
            baseProtein  = fullMeal.proteinGrams;
            baseCarbs    = fullMeal.carbGrams;
            baseFat      = fullMeal.fatGrams;
            baseCalories = fullMeal.totalCalories;
          } catch (_) {}
        }

        newMealLogs[mealType]!.add(_LoggedMeal(
          logId:             id,
          mealId:            mealId,
          name:              name,
          baseCalories:      baseCalories,
          baseProtein:       baseProtein,
          baseCarbs:         baseCarbs,
          baseFat:           baseFat,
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

    // Recompute streak now that today's log has changed on the backend
    _computeStreak();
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
          onDone: (addedItems, mealType) {
            // Group items by the meal type they were added under
            final grouped = <MealType, List<FoodItem>>{};
            for (final item in addedItems) {
              final t = _parseMealType(item.logMealType ?? mealType);
              grouped.putIfAbsent(t, () => []).add(item);
            }

            setState(() {
              for (final entry in grouped.entries) {
                _mealItems[entry.key] = entry.value;
              }
            });

            for (final entry in grouped.entries) {
              final t = entry.key;
              // For the originally opened meal type, pass oldItems so removed items get deleted
              _syncLog(t, t == type ? oldItems : const [], entry.value);
            }
          },
        ),
      ),
    ).then((_) => _loadLog());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      extendBody: true,
      body: Stack(
        children: [
          SafeArea(
            child: RefreshIndicator(
              color: const Color(0xFF8BC53F),
              onRefresh: () async {
                await Future.wait([
                  _loadLog(),
                  _loadWaterData(),
                  _loadProfileData(),
                  _computeStreak(),
                ]);
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    _header(),
                    const SizedBox(height: 14),
                    GestureDetector(onTap: _showStreakOverlay, child: _streakCard()),
                    const SizedBox(height: 16),
                    if (_logLoading)
                      const LinearProgressIndicator(color: Color(0xFF8BC53F), backgroundColor: Color(0xFFE0F7F3)),
                    _calorieCard(),
                    const SizedBox(height: 16),
                    _mealsSection(),
                    const SizedBox(height: 16),
                    _AnimatedWaterCard(
                      waterMl: _waterMl,
                      goalMl: _userSettings.waterGoalMl,
                      cupSizeMl: _userSettings.cupSizeMl,
                      onTap: _openWaterScreen,
                      onAddCup: _addCup,
                    ),
                    const SizedBox(height: 16),
                    _goalProgressCard(),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(child: _scanMenuOverlay()),
        ],
      ),
      bottomNavigationBar: CustomBottomNav(
        currentIndex: _navIndex,
        onTap: _handleNavTap,
        onAddTap: _toggleScanMenu,
        isMenuOpen: _isScanMenuOpen,
      ),
    );
  }

  Future<void> _handleNavTap(int index) async {
    if (index == _navIndex) return;
    if (index == 1) {
      await recipes_screen.loadLibrary();
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => recipes_screen.RecipesScreen()));
      if (mounted) _loadLog();
      return;
    }
    if (index == 2) {
      await meal_plan_screen.loadLibrary();
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) => meal_plan_screen.MealPlanScreen()))
          .then((_) => _loadLog());
      return;
    }
    if (index == 3) {
      await Future.wait([
        chat_screen.loadLibrary(),
        chat_sessions.loadLibrary(),
        chat_conv.loadLibrary(),
      ]);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => chat_sessions.ChatSessionsCubit()),
              BlocProvider(create: (_) => chat_conv.ConversationCubit()),
            ],
            child: chat_screen.ChatScreen(),
          ),
        ),
      );
      return;
    }
    setState(() => _navIndex = index);
  }

  Widget _header() {
    const dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final dayName = dayNames[_date.weekday - 1];
    final dateStr = '${_date.day}/${_date.month}/${_date.year}';
    final today = DateTime.now();
    final isToday = _date.year == today.year && _date.month == today.month && _date.day == today.day;

    void goToDay(DateTime d) {
      setState(() => _date = d);
      _loadLog();
      _loadWaterData();
      _loadBodyData();
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () => DatePickerModal.show(
            context,
            selectedDate: _date,
            onDateSelected: goToDay,
          ),
          child: const Icon(Icons.calendar_month, size: 26, color: Color(0xFF8BC53F)),
        ),
        const SizedBox(width: 2),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () => goToDay(_date.subtract(const Duration(days: 1))),
                child: const Icon(Icons.chevron_left, size: 28, color: Color(0xFF8BC53F)),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  '$dayName, $dateStr',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A)),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: isToday ? null : () => goToDay(_date.add(const Duration(days: 1))),
                child: Icon(Icons.chevron_right, size: 28, color: isToday ? const Color(0xFFCCCCCC) : const Color(0xFF8BC53F)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        GestureDetector(
          onTap: () async {
            await profile_screen.loadLibrary();
            if (!mounted) return;
            Navigator.push(context, MaterialPageRoute(builder: (_) => profile_screen.ProfilePage()));
          },
          child: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF8BC53F), width: 2),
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
        color: const Color(0xFFF3FFE4),
        child: Center(
          child: Text(
            _userName.isNotEmpty ? _userName[0].toUpperCase() : '?',
            style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF8BC53F), fontSize: 16),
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
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
        ],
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
                  Text('Edit Goal', style: TextStyle(fontSize: 12, color: Color(0xFF8BC53F), fontWeight: FontWeight.w600)),
                  SizedBox(width: 3),
                  Icon(Icons.edit_outlined, size: 13, color: Color(0xFF8BC53F)),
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
                        const Icon(Icons.local_fire_department, size: 16, color: Color(0xFF8BC53F)),
                        Text('$_totalCal',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A))),
                        Text('/ $_calGoal kcal',
                            style: const TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    _macroRow('Protein', _totalProtein, _proteinGoal, const Color(0xFF8BC53F), Icons.restaurant),
                    const SizedBox(height: 10),
                    _macroRow('Carbs', _totalCarb, _carbGoal, const Color(0xFFFF8F00), Icons.bakery_dining),
                    const SizedBox(height: 10),
                    _macroRow('Fats', _totalFat, _fatGoal, const Color(0xFF9C27B0), Icons.water_drop),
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
                  color: _totalCal > _calGoal ? const Color(0xFFFFEBEE) : const Color(0xFFF3FFE4),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(
                      _totalCal > _calGoal ? Icons.warning_amber_rounded : Icons.bar_chart_rounded,
                      size: 14,
                      color: _totalCal > _calGoal ? Colors.red : const Color(0xFF8BC53F),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _totalCal > _calGoal
                          ? '${(_totalCal - _calGoal).toInt()} kcal over!'
                          : '${(_calGoal - _totalCal).clamp(0, _calGoal)} kcal left',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _totalCal > _calGoal ? Colors.red : const Color(0xFF8BC53F),
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => SeeNutritionScreen(initialDate: _date)),
                ).then((_) => _loadLog()),
                child: const Row(
                  children: [
                    Text('See Nutrition',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF8BC53F))),
                    SizedBox(width: 2),
                    Icon(Icons.arrow_forward_ios_rounded, size: 11, color: Color(0xFF8BC53F)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macroRow(String label, double value, double goal, Color color, IconData icon) {
    final pct = goal > 0 ? (value / goal).clamp(0.0, 1.0) : 0.0;
    return Row(
      children: [
        Container(
          width: 28, height: 28,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Center(child: Icon(icon, color: color, size: 16)),
        ),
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
        color: const Color(0xFFF3FFE4),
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
              child: Icon(Icons.local_fire_department, size: 24, color: Color(0xFF8BC53F)),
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
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF8BC53F)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  _streakMotivation(),
                  style: const TextStyle(fontSize: 11, color: Color(0xFF8BC53F)),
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
                              color: hasLog ? const Color(0xFF8BC53F) : const Color(0xFFBDBDBD),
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
    const mealGoalFractions = {
      MealType.breakfast: 0.25,
      MealType.lunch:     0.35,
      MealType.dinner:    0.30,
      MealType.snacks:    0.10,
    };
    const mealDefs = [
      (MealType.breakfast, 'Breakfast', '🌅', 'assets/images/meal_breakfast.png', Color(0xFFFF8F00)),
      (MealType.lunch,     'Lunch',     '☀️', 'assets/images/meal_lunch.png',     Color(0xFF8BC53F)),
      (MealType.dinner,    'Dinner',    '🌙', 'assets/images/meal_dinner.png',    Color(0xFF1565C0)),
      (MealType.snacks,    'Snacks',    '🍎', 'assets/images/meal_snacks.svg',    Color(0xFFE91E63)),
    ];

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Today's Meals",
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
                GestureDetector(
                  onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => DailyLogScreen(initialDate: _date)),
                  ).then((_) => _loadLog()),
                  child: const Row(children: [
                    Text('View Details', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF8BC53F))),
                    SizedBox(width: 3),
                    Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Color(0xFF8BC53F)),
                  ]),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(mealDefs.length, (i) {
                final (type, label, emoji, imagePath, color) = mealDefs[i];
                final kcal = _mealItems[type]!
                        .fold<int>(0, (s, f) => s + f.scaledKcal(f.quantity).toInt()) +
                    _mealLogs[type]!.fold<int>(0, (s, m) => s + m.kcal.toInt());
                final mealGoal = (_calGoal * mealGoalFractions[type]!).round();
                return Padding(
                  padding: EdgeInsets.only(right: i < mealDefs.length - 1 ? 14 : 0),
                  child: _mealCard(
                    type, label, emoji, imagePath, kcal, mealGoal, color,
                    _mealItems[type]!, _mealLogs[type]!,
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mealCard(
    MealType type, String label, String emoji, String imagePath,
    int kcal, int mealGoal, Color color,
    List<FoodItem> items, List<_LoggedMeal> mealLogsList,
  ) {
    final hasFood = kcal > 0;

    void openDetail() {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TodaysMealsScreen(
            date: _date,
            calGoal: _calGoal,
            initialMeal: type,
          ),
        ),
      ).then((_) => _loadLog());
    }

    return GestureDetector(
      onTap: openDetail,
      child: SizedBox(
        width: 155,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 155,
              height: 155,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: imagePath.endsWith('.svg')
                          ? SvgPicture.asset(imagePath, fit: BoxFit.cover)
                          : Image.asset(imagePath, fit: BoxFit.cover,
                              errorBuilder: (ctx, err, st) => Container(color: color),
                            ),
                    ),
                  ),
                  if (hasFood)
                    Positioned(
                      top: 8, right: 8,
                      child: Container(
                        width: 26, height: 26,
                        decoration: const BoxDecoration(
                          color: Color(0xFF8BC53F),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check, size: 16, color: Colors.white),
                      ),
                    ),
                  Positioned(
                    bottom: -18,
                    right: -2,
                    child: GestureDetector(
                      onTap: () => _navigateToAddFood(type, label, emoji),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: 44, height: 44,
                        decoration: const BoxDecoration(
                          color: Color(0xFF8BC53F),
                          shape: BoxShape.circle,
                          boxShadow: [BoxShadow(color: Color(0x448BC53F), blurRadius: 8, offset: Offset(0, 3))],
                        ),
                        child: const Icon(Icons.add, size: 26, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            Text(label,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
            const SizedBox(height: 3),
            Text('$kcal kcal',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF8BC53F))),
          ],
        ),
      ),
    );
  }

  Widget _goalProgressCard() {
    final hasTarget = _targetWeightKg > 0 && _startWeightKg > 0 && _weightKg > 0;
    double weightPct = 0;
    double kgRemaining = 0;

    if (hasTarget) {
      final isLose = _goalType.toUpperCase().contains('LOSE');
      final isGain = _goalType.toUpperCase().contains('GAIN') || _goalType.toUpperCase().contains('MUSCLE');
      if (isLose && _startWeightKg > _targetWeightKg) {
        final total = _startWeightKg - _targetWeightKg;
        final done  = (_startWeightKg - _weightKg).clamp(0.0, total);
        weightPct   = (done / total).clamp(0.0, 1.0);
        kgRemaining = (_weightKg - _targetWeightKg).clamp(0.0, double.infinity);
      } else if (isGain && _targetWeightKg > _startWeightKg) {
        final total = _targetWeightKg - _startWeightKg;
        final done  = (_weightKg - _startWeightKg).clamp(0.0, total);
        weightPct   = (done / total).clamp(0.0, 1.0);
        kgRemaining = (_targetWeightKg - _weightKg).clamp(0.0, double.infinity);
      } else {
        weightPct = (_weightKg - _targetWeightKg).abs() < 2 ? 1.0 : 0.5;
      }
    }

    final pctInt = (weightPct * 100).round();
    final String motivation;
    if (!hasTarget || pctInt == 0) {
      motivation = "Let's get started!";
    } else if (pctInt < 25) {
      motivation = 'Building momentum!';
    } else if (pctInt < 50) {
      motivation = 'Keep going!';
    } else if (pctInt < 75) {
      motivation = "You're on track!";
    } else if (pctInt < 100) {
      motivation = 'Almost there!';
    } else {
      motivation = 'Goal reached! 🎉';
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                const Icon(Icons.track_changes_rounded, color: Color(0xFF8BC53F), size: 22),
                const SizedBox(width: 8),
                const Text('Goal Progress',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
              ]),
              GestureDetector(
                onTap: _openBodyScreen,
                child: const Row(children: [
                  Text('View Progress',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF8BC53F))),
                  SizedBox(width: 2),
                  Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF8BC53F)),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // ── Percentage + Curve ───────────────────────────────────
          SizedBox(
            height: 90,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Left: large % + motivation (fixed width so curve gets most space)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(children: [
                        TextSpan(
                          text: '$pctInt',
                          style: const TextStyle(
                            fontSize: 48, fontWeight: FontWeight.w900,
                            color: Color(0xFF1A1A1A), height: 1.0,
                          ),
                        ),
                        const TextSpan(
                          text: '%',
                          style: TextStyle(
                            fontSize: 26, fontWeight: FontWeight.w700,
                            color: Color(0xFF8BC53F),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 4),
                    Text(motivation,
                        style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
                  ],
                ),
                const SizedBox(width: 12),
                // Right: curve fills remaining space at full row height
                Expanded(
                  child: CustomPaint(
                    painter: _ProgressCurvePainter(progress: weightPct),
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // ── Current Weight card ──────────────────────────────────
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF3FFE4),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Text('Current Weight',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF8BC53F))),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: () => _adjustWeight(-0.1),
                        child: Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF8BC53F)),
                          ),
                          child: const Icon(Icons.remove, size: 18, color: Color(0xFF8BC53F)),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        children: [
                          Text(
                            _weightKg > 0 ? _weightKg.toStringAsFixed(1) : '—',
                            style: const TextStyle(
                              fontSize: 32, fontWeight: FontWeight.w900,
                              color: Color(0xFF1A1A1A), height: 1.0,
                            ),
                          ),
                          if (_weightKg > 0)
                            const Text('kg',
                                style: TextStyle(fontSize: 12, color: Color(0xFF8BC53F), fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(width: 16),
                      GestureDetector(
                        onTap: () => _adjustWeight(0.1),
                        child: Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF8BC53F)),
                          ),
                          child: const Icon(Icons.add, size: 18, color: Color(0xFF8BC53F)),
                        ),
                      ),
                    ],
                  ),
                  if (_targetWeightKg > 0) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.shopping_bag_outlined, size: 13, color: Color(0xFF8BC53F)),
                        const SizedBox(width: 4),
                        Text('Goal: ${_targetWeightKg.toStringAsFixed(1)} kg',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF8BC53F), fontWeight: FontWeight.w600)),
                        if (hasTarget && kgRemaining > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${kgRemaining.toStringAsFixed(1)} kg to go',
                              style: const TextStyle(fontSize: 11, color: Color(0xFF8BC53F), fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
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
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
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
                          behavior: HitTestBehavior.opaque,
                          child: Transform.translate(
                            offset: const Offset(0, -10),
                            child: Image.asset(
                              'assets/images/water.png',
                              width: 86,
                              height: 102,
                              fit: BoxFit.contain,
                            ),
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
  final double progress;
  final double phase;

  const _WaveFillPainter({required this.progress, required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final waterTop = size.height * (1.0 - progress);
    const amp = 5.0;

    void drawLayer(Color color, double phaseOffset) {
      final paint = Paint()..color = color..style = PaintingStyle.fill;
      final path = Path();
      path.moveTo(0, waterTop);
      for (double x = 0; x <= size.width; x += 2) {
        final y = waterTop +
            amp * math.sin((x / size.width + phase + phaseOffset) * 2 * math.pi);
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
          ..color = const Color(0xFF8BC53F)
          ..strokeWidth = 11
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.progress != progress;
}

class _ProgressCurvePainter extends CustomPainter {
  final double progress;
  const _ProgressCurvePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    final w = size.width;
    final h = size.height;

    // Start at bottom-left; end height rises with progress
    final startY = h * 0.90;
    final endY   = (h * (0.90 - p * 0.82)).clamp(h * 0.08, h * 0.90);
    // Leave room for dot radius on the right
    const dotR = 9.0;
    final endX = w - dotR;

    final path = Path()
      ..moveTo(0, startY)
      ..cubicTo(
        w * 0.35, startY,        // cp1: hold low across first third
        w * 0.65, endY + (startY - endY) * 0.10, // cp2: approach end smoothly
        endX,     endY,
      );

    // Filled gradient area below the curve
    final fillPath = Path.from(path)
      ..lineTo(endX, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..style = PaintingStyle.fill
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF8BC53F).withValues(alpha: 0.50),
            const Color(0xFF8BC53F).withValues(alpha: 0.06),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Curve line
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0xFF8BC53F)
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );

    // Hollow circle dot at endpoint
    canvas.drawCircle(Offset(endX, endY), dotR, Paint()..color = Colors.white);
    canvas.drawCircle(
      Offset(endX, endY), dotR,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0xFF8BC53F)
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(_ProgressCurvePainter old) => old.progress != progress;
}
