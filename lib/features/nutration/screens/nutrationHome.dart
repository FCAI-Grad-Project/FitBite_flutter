import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/widgets/custom_bottom_nav.dart';
import '../../Log/screens/logFood.dart' as log_screen;
import '../../Log/screens/daily_log_screen.dart';
import '../../Log/models/food_item.dart';
import '../models/nutrition_model.dart';
import 'water_screen.dart';
import 'see_nutrition_screen.dart';
import 'meal_detail_screen.dart';
import 'edit_goal_screen.dart';
import 'date_picker_modal.dart';
import '../../profile/screens/profile_screen.dart' deferred as profile_screen;
import '../../recipes/screens/recipes_screen.dart' deferred as recipes_screen;
import '../../meal_plan/screens/meal_plan_screen.dart' deferred as meal_plan_screen;
import '../../chat/screens/chat_screen.dart' deferred as chat_screen;
import '../../chat/cubits/chat_sessions_cubit.dart' deferred as chat_sessions;
import '../../chat/cubits/conversation_cubit.dart' deferred as chat_conv;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../progress/screens/progress_screen.dart';
import '../../scan/screens/scan_food_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/api_constants.dart';
import '../cubits/dashboard_cubit.dart';
import '../cubits/dashboard_state.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DashboardCubit()..init(),
      child: const _HomeScreenBody(),
    );
  }
}

class _HomeScreenBody extends StatefulWidget {
  const _HomeScreenBody();

  @override
  State<_HomeScreenBody> createState() => _HomeScreenBodyState();
}

class _HomeScreenBodyState extends State<_HomeScreenBody> {
  // Pure UI state — everything else lives in DashboardCubit.
  int _navIndex = 0;
  bool _isScanMenuOpen = false;

  // Meal-type header photos are user-customizable (see TodaysMealsScreen),
  // stored in SharedPreferences under the same 'meal_image_<TYPE>' keys so
  // a change there is reflected here instead of this card always showing
  // the default asset.
  final Map<MealType, String?> _customMealImages = {
    for (final t in MealType.values) t: null,
  };

  @override
  void initState() {
    super.initState();
    _loadCustomMealImages();
  }

  Future<void> _loadCustomMealImages() async {
    final prefs = await SharedPreferences.getInstance();
    final loaded = <MealType, String?>{
      for (final t in MealType.values) t: prefs.getString('meal_image_${_mealTypeStr(t)}'),
    };
    if (!mounted) return;
    setState(() => _customMealImages.addAll(loaded));
  }

  String _mealTypeStr(MealType type) {
    switch (type) {
      case MealType.breakfast: return 'BREAKFAST';
      case MealType.lunch:     return 'LUNCH';
      case MealType.dinner:    return 'DINNER';
      case MealType.snacks:    return 'SNACK';
    }
  }

  String _streakMotivation(int streakDays) {
    if (streakDays == 0) return 'Log today to start your streak!';
    if (streakDays == 1) return 'Great start, keep going!';
    if (streakDays < 4) return "You're building momentum!";
    if (streakDays < 7) return "You're on a roll!";
    if (streakDays < 14) return "You're doing amazing!";
    return 'Unstoppable! Keep it up!';
  }

  String _streakHistoryMessage(double consistencyRate) {
    if (consistencyRate >= 80) return 'Keep going! Consistency is the key to success.';
    if (consistencyRate >= 50) return 'Good progress! Keep building your habit.';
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

  void _showStreakOverlay(DashboardState state) {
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
                                  '${state.streakDays} Day Streak',
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: darkGreen),
                                ),
                                const SizedBox(height: 3),
                                Text(_streakMotivation(state.streakDays), style: const TextStyle(fontSize: 12, color: green)),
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
                          final hasLog = state.loggedWeekDays.contains(i);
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
                      value: '${state.streakDays}',
                      label: 'Current streak\ndays',
                    )),
                    const SizedBox(width: 10),
                    Expanded(child: _streakStatCard(
                      icon: Icons.military_tech,
                      iconColor: const Color(0xFFFFA000),
                      value: '${state.bestStreak}',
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
                      value: '${state.totalLoggedDays}',
                      label: 'Total streak\ntracked',
                    )),
                    const SizedBox(width: 10),
                    Expanded(child: _streakStatCard(
                      icon: Icons.emoji_events,
                      iconColor: const Color(0xFF7B1FA2),
                      value: '${state.consistencyRate.round()}%',
                      label: 'Consistency\nrate',
                    )),
                  ],
                ),
                const SizedBox(height: 20),

                // Streak History
                const Text('Streak History',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF1B1B1B))),
                const SizedBox(height: 4),
                Text(_streakHistoryMessage(state.consistencyRate), style: const TextStyle(fontSize: 12, color: green)),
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
                    final isLogged = state.allLoggedDates.contains(s);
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

  void _toggleScanMenu() {
    setState(() => _isScanMenuOpen = !_isScanMenuOpen);
  }

  void _closeScanMenu() {
    if (_isScanMenuOpen) setState(() => _isScanMenuOpen = false);
  }

  void _onFoodLogTap(DashboardState state) {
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
    _navigateToAddFood(state, type, label, emoji);
  }

  Future<void> _onScanFoodTap() async {
    _closeScanMenu();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScanFoodScreen()),
    );
    if (mounted) context.read<DashboardCubit>().loadLog();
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

  Widget _scanMenuOverlay(DashboardState state) {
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
                            onTap: () => _onFoodLogTap(state),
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

  Future<void> _openBodyScreen(DashboardState state) async {
    final cubit = context.read<DashboardCubit>();
    await cubit.flushPendingWeightSave();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewProgressPage(
          currentWeight: state.weightKg,
          startWeight: state.startWeightKg,
          targetWeight: state.targetWeightKg,
          goalType: state.goalType,
          heightCm: state.heightCm,
          waistCm: state.waistCm,
        ),
      ),
    );
    if (mounted) {
      await Future.wait([cubit.loadBodyData(), cubit.loadProfileData()]);
    }
  }

  void _openWaterScreen(DashboardState state) async {
    final cubit = context.read<DashboardCubit>();
    await cubit.loadWaterData();
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WaterScreen(
          date: state.date,
          initialWaterMl: state.waterMl,
          settings: state.userSettings,
          onChanged: (waterMl, settings) => cubit.setWaterFromScreen(waterMl, settings),
          onAddToBackend: cubit.addWaterAmount,
          onRemoveFromBackend: cubit.removeWaterAmount,
        ),
      ),
    ).then((_) => cubit.loadWaterData());
  }

  void _navigateToAddFood(DashboardState state, MealType type, String label, String emoji) {
    final cubit = context.read<DashboardCubit>();
    final oldItems = List<FoodItem>.from(state.mealItems[type]!);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => log_screen.FoodLogScreen(
          mealTitle: label,
          mealEmoji: emoji,
          logDate: state.date,
          items: List.from(state.mealItems[type]!),
          onScanCamera: _onScanFoodTap,
          onDone: (addedItems, mealType) {
            // Group items by the meal type they were added under
            final grouped = <MealType, List<FoodItem>>{};
            for (final item in addedItems) {
              final t = _parseMealType(item.logMealType ?? mealType);
              grouped.putIfAbsent(t, () => []).add(item);
            }
            cubit.applyAddedFoodItems(type, oldItems, grouped);
          },
        ),
      ),
    );
    // No cubit.loadLog() here: applyAddedFoodItems already updates state
    // optimistically and fires its own (unawaited) logIngredient POSTs in
    // the background. Reloading immediately after popping used to race
    // against those in-flight POSTs — if the GET won, it would overwrite
    // state with a server snapshot that didn't include the just-added
    // item(s) yet, making them briefly vanish from the dashboard.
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

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DashboardCubit, DashboardState>(
      listenWhen: (prev, curr) => curr.syncErrorMessage != null && curr.syncErrorMessage != prev.syncErrorMessage,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(state.syncErrorMessage!),
          backgroundColor: Colors.red,
        ));
        context.read<DashboardCubit>().clearSyncError();
      },
      builder: (context, state) {
        final cubit = context.read<DashboardCubit>();
        return Scaffold(
          backgroundColor: Colors.white,
          extendBody: true,
          body: Stack(
            children: [
              SafeArea(
                child: RefreshIndicator(
                  color: const Color(0xFF8BC53F),
                  onRefresh: cubit.refreshAll,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),
                        _header(state),
                        const SizedBox(height: 14),
                        GestureDetector(onTap: () => _showStreakOverlay(state), child: _streakCard(state)),
                        const SizedBox(height: 16),
                        if (state.logLoading)
                          const LinearProgressIndicator(color: Color(0xFF8BC53F), backgroundColor: Color(0xFFE0F7F3)),
                        _calorieCard(state),
                        const SizedBox(height: 16),
                        _mealsSection(state),
                        const SizedBox(height: 16),
                        _AnimatedWaterCard(
                          waterMl: state.waterMl,
                          goalMl: state.userSettings.waterGoalMl,
                          cupSizeMl: state.userSettings.cupSizeMl,
                          onTap: () => _openWaterScreen(state),
                          onAddCup: cubit.addCup,
                        ),
                        const SizedBox(height: 16),
                        _goalProgressCard(state),
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned.fill(child: _scanMenuOverlay(state)),
            ],
          ),
          bottomNavigationBar: CustomBottomNav(
            currentIndex: _navIndex,
            onTap: _handleNavTap,
            onAddTap: _toggleScanMenu,
            isMenuOpen: _isScanMenuOpen,
          ),
        );
      },
    );
  }

  Future<void> _handleNavTap(int index) async {
    if (index == _navIndex) return;
    final cubit = context.read<DashboardCubit>();
    if (index == 1) {
      await recipes_screen.loadLibrary();
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => recipes_screen.RecipesScreen()));
      if (mounted) cubit.loadLog();
      return;
    }
    if (index == 2) {
      await meal_plan_screen.loadLibrary();
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) => meal_plan_screen.MealPlanScreen()))
          .then((_) => cubit.loadLog());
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

  Widget _header(DashboardState state) {
    const dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final date = state.date;
    final dayName = dayNames[date.weekday - 1];
    final dateStr = '${date.day}/${date.month}/${date.year}';
    final today = DateTime.now();
    final isToday = date.year == today.year && date.month == today.month && date.day == today.day;
    final cubit = context.read<DashboardCubit>();

    void goToDay(DateTime d) => cubit.goToDay(d);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () => DatePickerModal.show(
            context,
            selectedDate: date,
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
                onTap: () => goToDay(date.subtract(const Duration(days: 1))),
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
                onTap: isToday ? null : () => goToDay(date.add(const Duration(days: 1))),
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
            await Navigator.push(context, MaterialPageRoute(builder: (_) => profile_screen.ProfilePage()));
            // Profile/Edit Profile can change the avatar, weight, or goals —
            // DashboardCubit lives above this route and isn't recreated on
            // return, so without this Home keeps showing pre-edit data until
            // a manual pull-to-refresh.
            if (mounted) context.read<DashboardCubit>().refreshAll();
          },
          child: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF8BC53F), width: 2),
            ),
            child: ClipOval(
              child: state.profileImageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: state.profileImageUrl!,
                      cacheKey: ApiConstants.imageCacheKey(state.profileImageUrl!),
                      fit: BoxFit.cover,
                      errorWidget: (_, _, _) => _avatarFallback(state))
                  : _avatarFallback(state),
            ),
          ),
        ),
      ],
    );
  }

  Widget _avatarFallback(DashboardState state) => Container(
        color: const Color(0xFFF3FFE4),
        child: Center(
          child: Text(
            state.userName.isNotEmpty ? state.userName[0].toUpperCase() : '?',
            style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF8BC53F), fontSize: 16),
          ),
        ),
      );

  Widget _calorieCard(DashboardState state) {
    final totalCal = state.totalCal;
    final calGoal = state.calGoal;
    final calPct = calGoal > 0 ? (totalCal / calGoal).clamp(0.0, 1.0) : 0.0;
    final cubit = context.read<DashboardCubit>();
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
                      onSaved: (_) => cubit.loadProfileData(),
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
                        Text('$totalCal',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A))),
                        Text('/ $calGoal kcal',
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
                    _macroRow('Protein', state.totalProtein, state.proteinGoal, const Color(0xFF8BC53F), Icons.restaurant),
                    const SizedBox(height: 10),
                    _macroRow('Carbs', state.totalCarb, state.carbGoal, const Color(0xFFFF8F00), Icons.bakery_dining),
                    const SizedBox(height: 10),
                    _macroRow('Fats', state.totalFat, state.fatGoal, const Color(0xFF9C27B0), Icons.water_drop),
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
                  color: totalCal > calGoal ? const Color(0xFFFFEBEE) : const Color(0xFFF3FFE4),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(
                      totalCal > calGoal ? Icons.warning_amber_rounded : Icons.bar_chart_rounded,
                      size: 14,
                      color: totalCal > calGoal ? Colors.red : const Color(0xFF8BC53F),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      totalCal > calGoal
                          ? '${(totalCal - calGoal).toInt()} kcal over!'
                          : '${(calGoal - totalCal).clamp(0, calGoal)} kcal left',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: totalCal > calGoal ? Colors.red : const Color(0xFF8BC53F),
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => SeeNutritionScreen(initialDate: state.date)),
                ).then((_) => cubit.loadLog()),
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

  Widget _streakCard(DashboardState state) {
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
                  '${state.streakDays} Day Streak',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF8BC53F)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  _streakMotivation(state.streakDays),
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
                    final hasLog = state.loggedWeekDays.contains(i);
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

  Widget _mealsSection(DashboardState state) {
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
                    MaterialPageRoute(builder: (_) => DailyLogScreen(initialDate: state.date)),
                  ).then((_) => context.read<DashboardCubit>().loadLog()),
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
                final kcal = state.mealItems[type]!
                        .fold<int>(0, (s, f) => s + f.scaledKcal(f.gramsFor(f.quantity, f.unit) ?? f.quantity).toInt()) +
                    state.mealLogs[type]!.fold<int>(0, (s, m) => s + m.kcal.toInt());
                final mealGoal = (state.calGoal * mealGoalFractions[type]!).round();
                return Padding(
                  padding: EdgeInsets.only(right: i < mealDefs.length - 1 ? 14 : 0),
                  child: _mealCard(
                    state, type, label, emoji, imagePath, kcal, mealGoal, color,
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mealCardImage(MealType type, String defaultAsset, Color color) {
    final customPath = _customMealImages[type];
    if (customPath != null) {
      return Image.file(
        File(customPath),
        fit: BoxFit.cover,
        errorBuilder: (ctx, err, st) => _mealDefaultAsset(defaultAsset, color),
      );
    }
    return _mealDefaultAsset(defaultAsset, color);
  }

  Widget _mealDefaultAsset(String path, Color color) {
    if (path.endsWith('.svg')) {
      return SvgPicture.asset(path, fit: BoxFit.cover);
    }
    return Image.asset(path, fit: BoxFit.cover,
        errorBuilder: (ctx, err, st) => Container(color: color));
  }

  Widget _mealCard(
    DashboardState state,
    MealType type, String label, String emoji, String imagePath,
    int kcal, int mealGoal, Color color,
  ) {
    final hasFood = kcal > 0;
    final cubit = context.read<DashboardCubit>();

    void openDetail() {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TodaysMealsScreen(
            date: state.date,
            calGoal: state.calGoal,
            initialMeal: type,
          ),
        ),
      ).then((_) {
        cubit.loadLog();
        _loadCustomMealImages();
      });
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
                      child: _mealCardImage(type, imagePath, color),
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
                      onTap: () => _navigateToAddFood(state, type, label, emoji),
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

  Widget _goalProgressCard(DashboardState state) {
    final targetWeightKg = state.targetWeightKg;
    final startWeightKg = state.startWeightKg;
    final weightKg = state.weightKg;
    final hasTarget = targetWeightKg > 0 && startWeightKg > 0 && weightKg > 0;
    double weightPct = 0;
    double kgRemaining = 0;

    if (hasTarget) {
      final isLose = state.goalType.toUpperCase().contains('LOSE');
      final isGain = state.goalType.toUpperCase().contains('GAIN') || state.goalType.toUpperCase().contains('MUSCLE');
      if (isLose && startWeightKg > targetWeightKg) {
        final total = startWeightKg - targetWeightKg;
        final done  = (startWeightKg - weightKg).clamp(0.0, total);
        weightPct   = (done / total).clamp(0.0, 1.0);
        kgRemaining = (weightKg - targetWeightKg).clamp(0.0, double.infinity);
      } else if (isGain && targetWeightKg > startWeightKg) {
        final total = targetWeightKg - startWeightKg;
        final done  = (weightKg - startWeightKg).clamp(0.0, total);
        weightPct   = (done / total).clamp(0.0, 1.0);
        kgRemaining = (targetWeightKg - weightKg).clamp(0.0, double.infinity);
      } else {
        weightPct = (weightKg - targetWeightKg).abs() < 2 ? 1.0 : 0.5;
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

    final cubit = context.read<DashboardCubit>();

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
                onTap: () => _openBodyScreen(state),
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
                        onTap: () => cubit.adjustWeight(-0.1, onMissingMeasurements: () {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Complete your measurements in Body Measurements first'),
                              backgroundColor: Color(0xFF8BC53F),
                            ),
                          );
                        }),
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
                            weightKg > 0 ? weightKg.toStringAsFixed(1) : '—',
                            style: const TextStyle(
                              fontSize: 32, fontWeight: FontWeight.w900,
                              color: Color(0xFF1A1A1A), height: 1.0,
                            ),
                          ),
                          if (weightKg > 0)
                            const Text('kg',
                                style: TextStyle(fontSize: 12, color: Color(0xFF8BC53F), fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(width: 16),
                      GestureDetector(
                        onTap: () => cubit.adjustWeight(0.1, onMissingMeasurements: () {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Complete your measurements in Body Measurements first'),
                              backgroundColor: Color(0xFF8BC53F),
                            ),
                          );
                        }),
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
                  if (targetWeightKg > 0) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.shopping_bag_outlined, size: 13, color: Color(0xFF8BC53F)),
                        const SizedBox(width: 4),
                        Text('Goal: ${targetWeightKg.toStringAsFixed(1)} kg',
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
