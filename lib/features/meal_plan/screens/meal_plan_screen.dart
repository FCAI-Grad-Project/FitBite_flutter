import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/meal_plan_model.dart';
import '../services/meal_plan_service.dart';
import '../../nutration/services/goals_service.dart';
import '../../../core/widgets/custom_bottom_nav.dart';
import '../../recipes/screens/recipes_screen.dart';
import '../../chat/screens/chat_screen.dart';
import '../../chat/cubits/chat_sessions_cubit.dart';
import '../../chat/cubits/conversation_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MealPlanScreen extends StatefulWidget {
  const MealPlanScreen({super.key});

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  static const _green = Color(0xFF78B13F);
  static const _gray = Color(0xFF718096);
  static const _bgGreen = Color(0xFFF3FFE4);
  static const _bgBlue = Color(0xFFF0F5FF);

  final _service = MealPlanService();
  final _goalsService = GoalsService();

  DateTime _selectedDate = DateTime.now();
  late DateTime _weekStart;

  MealPlan? _plan;
  MealPlanSuggestions _suggestions = {};
  bool _hasPreviousPlans = false;
  bool _loading = true;

  DateTime _genStart = DateTime.now();
  DateTime _genEnd = DateTime.now().add(const Duration(days: 4));
  bool _generating = false;

  UserGoals? _goals;

  final Map<String, Map<String, MealPlanEntry>> _entries = {};
  final Set<String> _addingSlots = {};

  static const _mealOrder = ['BREAKFAST', 'LUNCH', 'DINNER', 'SNACK'];
  static const _mealLabels = {
    'BREAKFAST': 'Breakfast',
    'LUNCH': 'Lunch',
    'DINNER': 'Dinner',
    'SNACK': 'Snack',
  };

  @override
  void initState() {
    super.initState();
    _weekStart = _mondayOf(DateTime.now());
    _init();
  }

  Future<void> _init() async {
    await Future.wait([_loadGoals(), _checkAndLoadPlan()]);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadGoals() async {
    _goals = await _goalsService.getGoals();
  }

  Future<void> _checkAndLoadPlan() async {
    try {
      final result = await _service.getMealPlans(page: 1, limit: 50);
      if (result.plans.isNotEmpty) {
        _hasPreviousPlans = true;
        // Always show the newest plan first
        final sorted = List<MealPlan>.from(result.plans)
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        _plan = sorted.first;
        _suggestions = await _service.getSuggestions(_plan!.id);
        await _loadEntriesFor(_plan!.id);
      }
    } catch (_) {}
  }

  Future<void> _loadEntriesFor(String planId) async {
    try {
      final list = await _service.getMealEntries(planId);
      for (final e in list) {
        final dateKey = e.plannedDate.length > 10
            ? e.plannedDate.substring(0, 10)
            : e.plannedDate;
        _entries.putIfAbsent(dateKey, () => {})[e.mealType] = e;
      }
    } catch (_) {}
  }

  DateTime _mondayOf(DateTime d) => d.subtract(Duration(days: d.weekday - 1));

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _slotKey(DateTime d, String type) => '${_dateKey(d)}_$type';

  List<SuggestedMeal> _suggestionsFor(DateTime d, String type) =>
      _suggestions[_dateKey(d)]?[type] ?? [];

  MealPlanEntry? _entryFor(DateTime d, String type) =>
      _entries[_dateKey(d)]?[type];

  // Opens start date picker then end date picker, then generates
  Future<void> _pickDateRangeThenGenerate() async {
    final start = await showDatePicker(
      context: context,
      initialDate: _genStart,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Select Start Date',
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: _green),
        ),
        child: child!,
      ),
    );
    if (start == null || !mounted) return;

    final end = await showDatePicker(
      context: context,
      initialDate: start.add(const Duration(days: 4)),
      firstDate: start.add(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Select End Date',
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: _green),
        ),
        child: child!,
      ),
    );
    if (end == null || !mounted) return;

    setState(() {
      _genStart = start;
      _genEnd = end;
    });
    await _generatePlan();
  }

  Future<void> _generatePlan() async {
    setState(() => _generating = true);
    try {
      final plan = await _service.createMealPlan(
        description: 'My meal plan',
        startDate: _genStart,
        endDate: _genEnd,
      );
      final suggestions = await _service.getSuggestions(plan.id);
      if (!mounted) return;
      _entries.clear();
      await _loadEntriesFor(plan.id);
      if (!mounted) return;
      setState(() {
        _plan = plan;
        _suggestions = suggestions;
        _hasPreviousPlans = true;
        _selectedDate = DateTime.now();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _addMealToSlot(
      DateTime date, String mealType, SuggestedMeal meal) async {
    if (_plan == null) return;
    final key = _slotKey(date, mealType);
    setState(() => _addingSlots.add(key));
    try {
      final entry = await _service.addMealEntry(
        planId: _plan!.id,
        mealId: meal.id,
        plannedDate: date,
        mealType: mealType,
      );
      if (!mounted) return;
      setState(
          () => _entries.putIfAbsent(_dateKey(date), () => {})[mealType] = entry);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _addingSlots.remove(key));
    }
  }

  Future<void> _removeEntry(DateTime date, String mealType) async {
    final entry = _entryFor(date, mealType);
    if (entry == null || _plan == null) return;
    try {
      await _service.deleteMealEntry(planId: _plan!.id, entryId: entry.id);
      if (!mounted) return;
      setState(() => _entries[_dateKey(date)]?.remove(mealType));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }
  }

  void _showSuggestionsSheet(DateTime date, String mealType) {
    final list = _suggestionsFor(date, mealType);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SuggestionsSheet(
        mealType: _mealLabels[mealType] ?? mealType,
        suggestions: list,
        onPick: (meal) {
          Navigator.pop(context);
          _addMealToSlot(date, mealType, meal);
        },
      ),
    );
  }

  void _showPreviousPlansSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PreviousPlansSheet(
        service: _service,
        onPick: (plan) async {
          Navigator.pop(context);
          setState(() => _loading = true);
          try {
            final suggestions = await _service.getSuggestions(plan.id);
            _entries.clear();
            await _loadEntriesFor(plan.id);
            if (!mounted) return;
            setState(() {
              _plan = plan;
              _suggestions = suggestions;
              _selectedDate = DateTime.now();
              _loading = false;
            });
          } catch (e) {
            if (!mounted) return;
            setState(() => _loading = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
            );
          }
        },
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: _green))
            : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _calendarStrip(),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _dailyTargetCard(),
                          const SizedBox(height: 20),
                          _todaysMealsHeader(),
                          const SizedBox(height: 16),
                          _mealsTimeline(),
                          const SizedBox(height: 28),
                          _mealPlannerSection(),
                          const SizedBox(height: 100),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
      bottomNavigationBar: CustomBottomNav(
        currentIndex: 2,
        onTap: (i) {
          if (i == 0) {
            Navigator.pop(context);
          } else if (i == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const RecipesScreen()),
            );
          } else if (i == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MultiBlocProvider(
                  providers: [
                    BlocProvider(create: (_) => ChatSessionsCubit()),
                    BlocProvider(create: (_) => ConversationCubit()),
                  ],
                  child: const ChatScreen(),
                ),
              ),
            );
          }
        },
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Calendar strip
  // ─────────────────────────────────────────────────────────────────────────

  Widget _calendarStrip() {
    const monthAbbr = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    const monthFull = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    final weekDays =
        List.generate(7, (i) => _weekStart.add(Duration(days: i)));

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => setState(() {
                  _weekStart = _weekStart.subtract(const Duration(days: 7));
                }),
                child: const Icon(Icons.chevron_left_rounded,
                    size: 28, color: Color(0xFF555555)),
              ),
              Row(
                children: [
                  const Icon(Icons.calendar_month_outlined,
                      size: 15, color: Color(0xFF555555)),
                  const SizedBox(width: 5),
                  Text(
                    '${monthFull[_selectedDate.month - 1]}, ${_selectedDate.day} '
                    '${monthAbbr[_selectedDate.month - 1]} ${_selectedDate.year}',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => setState(() {
                  _weekStart = _weekStart.add(const Duration(days: 7));
                }),
                child: const Icon(Icons.chevron_right_rounded,
                    size: 28, color: Color(0xFF555555)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                .map((d) => Expanded(
                      child: Center(
                        child: Text(d,
                            style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF888888),
                                fontWeight: FontWeight.w500)),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 6),
          Row(
            children: weekDays.map((day) {
              final isSelected = _sameDay(day, _selectedDate);
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedDate = day),
                  child: Center(
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: isSelected ? _green : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${day.day}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFF1B1B1B),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Daily Target card
  // ─────────────────────────────────────────────────────────────────────────

  Widget _dailyTargetCard() {
    final kcal = _goals?.calorieGoal ?? 0;
    final protein = _goals?.proteinGoal?.toInt() ?? 0;
    final carbs = _goals?.carbGoal?.toInt() ?? 0;
    final fat = _goals?.fatGoal?.toInt() ?? 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF72AA12), Color(0xFF0D3B23)],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Daily Target',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      kcal > 0 ? kcal.toStringAsFixed(0) : '—',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                          height: 1.1),
                    ),
                    if (kcal > 0)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 4, left: 5),
                        child: Text('kcal',
                            style: TextStyle(
                                color: Colors.white70, fontSize: 14)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _macroRow(
                const Icon(Icons.egg_alt_outlined, size: 14, color: Color(0xFF8BC53F)),
                const Color(0xFF8BC53F),
                'Protein',
                protein,
              ),
              const SizedBox(height: 8),
              _macroRow(
                const Icon(Icons.grain, size: 14, color: Color(0xFFFF8F00)),
                const Color(0xFFFF8F00),
                'Carbs',
                carbs,
              ),
              const SizedBox(height: 8),
              _macroRow(
                const Icon(Icons.water_drop_outlined, size: 14, color: Color(0xFF9C27B0)),
                const Color(0xFF9C27B0),
                'Fats',
                fat,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macroRow(Widget iconWidget, Color color, String label, int value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.22),
            shape: BoxShape.circle,
          ),
          child: Center(child: iconWidget),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 52,
          child: Text(label,
              style: const TextStyle(color: Colors.white60, fontSize: 12)),
        ),
        Text(
          value > 0 ? '$value' : '—',
          style: const TextStyle(
              color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Today's Meals header
  // ─────────────────────────────────────────────────────────────────────────

  Widget _todaysMealsHeader() {
    const dayNames = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday',
      'Friday', 'Saturday', 'Sunday'
    ];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return Text(
      "Today's Meals — ${dayNames[_selectedDate.weekday - 1]}, "
      '${_selectedDate.day} ${months[_selectedDate.month - 1]}',
      style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: Color(0xFF1B1B1B)),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Meals timeline
  // ─────────────────────────────────────────────────────────────────────────

  Widget _mealsTimeline() {
    return Column(
      children: List.generate(_mealOrder.length, (i) {
        final type = _mealOrder[i];
        final isLast = i == _mealOrder.length - 1;
        final suggestions = _suggestionsFor(_selectedDate, type);
        final entry = _entryFor(_selectedDate, type);
        final isPlanned = entry != null;
        final meal = suggestions.isNotEmpty ? suggestions.first : null;
        final isAdding = _addingSlots.contains(_slotKey(_selectedDate, type));

        return Padding(
          padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
          child: _mealCard(
            type: type,
            mealIndex: i,
            meal: meal,
            isPlanned: isPlanned,
            isAdding: isAdding,
            onAdd: () => _showSuggestionsSheet(_selectedDate, type),
            onRemove: () => _removeEntry(_selectedDate, type),
          ),
        );
      }),
    );
  }

  Widget _mealCard({
    required String type,
    required int mealIndex,
    required SuggestedMeal? meal,
    required bool isPlanned,
    required bool isAdding,
    required VoidCallback onAdd,
    required VoidCallback onRemove,
  }) {
    final label = _mealLabels[type] ?? type;

    BoxDecoration imgDeco;
    switch (mealIndex) {
      case 0:
        imgDeco = const BoxDecoration(
          color: Color(0xFFF1F5F9),
          borderRadius: BorderRadius.all(Radius.circular(13)),
        );
        break;
      case 1:
        imgDeco = const BoxDecoration(
          color: Color(0xFF78B13F),
          borderRadius: BorderRadius.all(Radius.circular(13)),
        );
        break;
      case 2:
        imgDeco = const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF78B13F), Color(0xFF718096)],
            stops: [0.0, 0.2548],
          ),
          borderRadius: BorderRadius.all(Radius.circular(13)),
        );
        break;
      case 3:
        imgDeco = const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF718096), Colors.white],
          ),
          borderRadius: BorderRadius.all(Radius.circular(13)),
        );
        break;
      default:
        imgDeco = const BoxDecoration(
          color: Color(0xFFF1F5F9),
          borderRadius: BorderRadius.all(Radius.circular(13)),
        );
    }

    final iconColor = (mealIndex == 0)
        ? const Color(0xFFAAAAAA)
        : (mealIndex == 3 ? _gray : Colors.white.withValues(alpha: 0.9));

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: imgDeco,
            child: Icon(_iconFor(mealIndex), color: iconColor, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1B1B1B))),
                const SizedBox(height: 3),
                if (meal != null) ...[
                  Text(meal.name,
                      style:
                          const TextStyle(fontSize: 12, color: Color(0xFF888888)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text('${meal.calories} kcal',
                      style: const TextStyle(
                          fontSize: 12,
                          color: _green,
                          fontWeight: FontWeight.w600)),
                ] else
                  const Text('Not Planned',
                      style:
                          TextStyle(fontSize: 12, color: Color(0xFF888888))),
              ],
            ),
          ),
          const SizedBox(width: 6),
          if (isAdding)
            const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: _green))
          else if (isPlanned)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF3FFE4),
                    shape: BoxShape.circle,
                  ),
                  child:
                      const Icon(Icons.check_rounded, color: _green, size: 18),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: onRemove,
                  child: const Icon(Icons.more_horiz,
                      color: Color(0xFFAAAAAA), size: 22),
                ),
              ],
            )
          else
            GestureDetector(
              onTap: meal != null ? onAdd : null,
              child: SizedBox(
                width: 32,
                height: 32,
                child: CustomPaint(
                  painter: _DashedCirclePainter(
                    color: meal != null
                        ? const Color(0xFFBBBBBB)
                        : const Color(0xFFDDDDDD),
                  ),
                  child: Center(
                    child: Icon(Icons.add,
                        size: 16,
                        color: meal != null
                            ? const Color(0xFFAAAAAA)
                            : const Color(0xFFCCCCCC)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  IconData _iconFor(int index) {
    const icons = [
      Icons.wb_sunny_outlined,
      Icons.lunch_dining_outlined,
      Icons.nightlight_outlined,
      Icons.apple_outlined,
    ];
    return icons[index % icons.length];
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Meal Planner section
  // ─────────────────────────────────────────────────────────────────────────

  Widget _mealPlannerSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Meal Planner',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1B1B1B))),
                  SizedBox(height: 2),
                  Text('Let the AI build your perfect plan',
                      style:
                          TextStyle(fontSize: 12, color: Color(0xFF888888))),
                ],
              ),
            ),
            const Icon(Icons.keyboard_arrow_up_rounded,
                size: 26, color: Color(0xFF888888)),
          ],
        ),
        const SizedBox(height: 16),
        _generateCard(),
        if (_hasPreviousPlans) ...[
          const SizedBox(height: 12),
          _previousPlansCard(),
        ],
        const SizedBox(height: 14),
        Row(
          children: const [
            Icon(Icons.update_rounded, size: 14, color: Color(0xFF888888)),
            SizedBox(width: 5),
            Expanded(
              child: Text(
                'You can customize everything after the plan is generated.',
                style: TextStyle(fontSize: 11, color: Color(0xFF888888)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _generateCard() {
    final days = _genEnd.difference(_genStart).inDays + 1;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _bgGreen,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFCFEDAA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child:
                    const Icon(Icons.auto_awesome, color: _green, size: 18),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Generate New Plan',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1B1B1B))),
                    SizedBox(height: 2),
                    Text(
                        'Not sure what to eat?\nLet our AI build your perfect plan',
                        style: TextStyle(
                            fontSize: 11, color: Color(0xFF666666))),
                  ],
                ),
              ),
              _generating
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: _green))
                  : GestureDetector(
                      // Tap > to pick date range then generate
                      onTap: _pickDateRangeThenGenerate,
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.arrow_forward_ios_rounded,
                            size: 13, color: _green),
                      ),
                    ),
            ],
          ),
          const SizedBox(height: 14),
          // Date display — read-only, dates update after picker flow
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _datePill(label: 'Start', date: _genStart),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(Icons.arrow_forward_rounded,
                      size: 16, color: Color(0xFF888888)),
                ),
                _datePill(label: 'End', date: _genEnd),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: _bgGreen,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFB5D98C)),
                  ),
                  child: Text(
                    '$days days plan',
                    style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: _green),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Display-only date pill (no tap — dates are set via the > button flow)
  Widget _datePill({required String label, required DateTime date}) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 10,
                color: Color(0xFF888888),
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 2),
        Text(
          '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}',
          style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1B1B1B)),
        ),
      ],
    );
  }

  Widget _previousPlansCard() {
    return GestureDetector(
      onTap: _showPreviousPlansSheet,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _bgBlue,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFD0DEF5)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.history_rounded,
                  color: Colors.blue.shade400, size: 20),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Previous Plans',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1B1B1B))),
                  SizedBox(height: 2),
                  Text('Browse and load any of your previous plans',
                      style:
                          TextStyle(fontSize: 11, color: Color(0xFF666666))),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: Colors.blue.shade400),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Dashed circle border painter
// ─────────────────────────────────────────────────────────────────────────────

class _DashedCirclePainter extends CustomPainter {
  final Color color;
  const _DashedCirclePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 1.5;
    const dashCount = 14;
    const totalAngle = math.pi * 2;
    const dashAngle = totalAngle / dashCount * 0.5;
    const gapAngle = totalAngle / dashCount * 0.5;

    double angle = -math.pi / 2;
    for (int i = 0; i < dashCount; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        angle,
        dashAngle,
        false,
        paint,
      );
      angle += dashAngle + gapAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter old) =>
      old.color != color;
}

// ─────────────────────────────────────────────────────────────────────────────
// Previous Plans bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

class _PreviousPlansSheet extends StatefulWidget {
  final MealPlanService service;
  final void Function(MealPlan) onPick;

  const _PreviousPlansSheet({required this.service, required this.onPick});

  @override
  State<_PreviousPlansSheet> createState() => _PreviousPlansSheetState();
}

class _PreviousPlansSheetState extends State<_PreviousPlansSheet> {
  static const _green = Color(0xFF78B13F);

  List<MealPlan> _plans = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await widget.service.getMealPlans(page: 1, limit: 50);
      final sorted = List<MealPlan>.from(result.plans)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (mounted) setState(() { _plans = sorted; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.72),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
                color: const Color(0xFFDDDDDD),
                borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(Icons.history_rounded,
                    color: Colors.blue.shade400, size: 20),
                const SizedBox(width: 8),
                const Text('Previous Plans',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(color: _green),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(_error!,
                  style: const TextStyle(color: Colors.red)),
            )
          else if (_plans.isEmpty)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Text('No previous plans found',
                  style: TextStyle(color: Color(0xFF888888))),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                itemCount: _plans.length,
                separatorBuilder: (_, i) => const SizedBox(height: 10),
                itemBuilder: (ctx, i) => _planTile(_plans[i]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _planTile(MealPlan plan) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    String fmt(DateTime d) =>
        '${d.day} ${months[d.month - 1]} ${d.year}';
    final days = plan.endDate.difference(plan.startDate).inDays + 1;

    return GestureDetector(
      onTap: () => widget.onPick(plan),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FBF5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE0EDD0)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: const Color(0xFFF3FFE4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.calendar_today_outlined,
                  color: _green, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${fmt(plan.startDate)} → ${fmt(plan.endDate)}',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1B1B1B)),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$days days',
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xFF888888)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 13, color: Color(0xFF888888)),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Suggestions bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

class _SuggestionsSheet extends StatelessWidget {
  final String mealType;
  final List<SuggestedMeal> suggestions;
  final void Function(SuggestedMeal) onPick;

  const _SuggestionsSheet({
    required this.mealType,
    required this.suggestions,
    required this.onPick,
  });

  static const _green = Color(0xFF78B13F);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF5F7F5),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                  color: const Color(0xFFDDDDDD),
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, color: _green, size: 18),
                const SizedBox(width: 8),
                Text('AI Suggestions — $mealType',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.5),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              itemCount: suggestions.length,
              separatorBuilder: (ctx, i) => const SizedBox(height: 10),
              itemBuilder: (ctx, i) {
                final m = suggestions[i];
                return GestureDetector(
                  onTap: () => onPick(m),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFEEEEEE)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.name,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1B1B1B))),
                              const SizedBox(height: 5),
                              Wrap(
                                spacing: 8,
                                children: [
                                  _chip('${m.calories} kcal',
                                      const Color(0xFF1B1B1B)),
                                  _chip('P ${m.proteinGrams.toInt()}g',
                                      Colors.blue),
                                  _chip('C ${m.carbGrams.toInt()}g',
                                      Colors.orange),
                                  _chip('F ${m.fatGrams.toInt()}g',
                                      Colors.redAccent),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Row(
                                children: [
                                  const Icon(Icons.timer_outlined,
                                      size: 12, color: Color(0xFF888888)),
                                  const SizedBox(width: 3),
                                  Text('${m.estimatedTimeMin} min',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF888888))),
                                  const SizedBox(width: 8),
                                  Text(
                                      '${m.servingSize.toInt()} ${m.servingUnit}',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF888888))),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3FFE4),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.add,
                              color: _green, size: 20),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String text, Color color) {
    return Text(text,
        style: TextStyle(
            fontSize: 11, color: color, fontWeight: FontWeight.w600));
  }
}
