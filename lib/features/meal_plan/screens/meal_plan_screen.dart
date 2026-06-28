import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/meal_plan_model.dart';
import '../services/meal_plan_service.dart';
import '../../nutration/services/goals_service.dart';
import '../../../core/widgets/custom_bottom_nav.dart';
import '../../../core/services/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../recipes/screens/recipes_screen.dart';
import '../../chat/screens/chat_screen.dart';
import '../../chat/cubits/chat_sessions_cubit.dart';
import '../../chat/cubits/conversation_cubit.dart';
import '../../Log/services/log_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class _MealDisplay {
  final String name;
  final int calories;
  const _MealDisplay(this.name, this.calories);
}

class _PickerMeal {
  final String id;
  final String name;
  final int calories;
  final int protein;
  final int carbs;
  final int fat;

  const _PickerMeal({
    required this.id,
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  static _PickerMeal? tryFromJson(dynamic json) {
    try {
      if (json is! Map) return null;
      final id = json['id']?.toString() ?? '';
      final name = json['name']?.toString() ?? '';
      if (id.isEmpty) return null;
      final protein = (json['protein_grams'] as num? ?? 0).toInt();
      final carbs = (json['carb_grams'] as num? ?? 0).toInt();
      final fat = (json['fat_grams'] as num? ?? 0).toInt();
      final calories = protein * 4 + carbs * 4 + fat * 9;
      return _PickerMeal(
        id: id,
        name: name.isEmpty ? 'Unknown' : name,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
      );
    } catch (_) {
      return null;
    }
  }
}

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

  // Persists the user-selected plan ID across screen recreations (e.g. nav pop/push)
  static String? _lastSelectedPlanId;

  // Tracks slots (planId -> Set<slotKey>) explicitly deleted by the user so that
  // suggestions don't reappear for those slots even after going home and returning.
  static final Map<String, Set<String>> _deletedSlots = {};

  final _service = MealPlanService();
  final _goalsService = GoalsService();
  final _logService = LogService();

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
  // Stores display name/calories for meals added in this session (recipe or suggestion)
  final Map<String, Map<String, _MealDisplay>> _plannedDisplay = {};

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
      debugPrint('[MealPlan] plans found: ${result.plans.length}');
      if (result.plans.isNotEmpty) {
        _hasPreviousPlans = true;
        final sorted = List<MealPlan>.from(result.plans)
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        // Restore the last user-selected plan; fall back to newest if not found.
        _plan = _lastSelectedPlanId != null
            ? sorted.firstWhere(
                (p) => p.id == _lastSelectedPlanId,
                orElse: () => sorted.first,
              )
            : sorted.first;
        _lastSelectedPlanId = _plan!.id;
        debugPrint('[MealPlan] active plan: ${_plan!.id} | ${_plan!.startDate} → ${_plan!.endDate}');
        _suggestions = await _service.getSuggestions(_plan!.id);
        debugPrint('[MealPlan] suggestion date keys: ${_suggestions.keys.toList()}');
        await _loadEntriesFor(_plan!.id);
        debugPrint('[MealPlan] entry date keys: ${_entries.keys.toList()}');
        debugPrint('[MealPlan] selected date key: ${_dateKey(_selectedDate)}');
        _adjustSelectedDateForPlan(_plan!);
        debugPrint('[MealPlan] adjusted selected date: ${_dateKey(_selectedDate)}');
      }
    } catch (e) {
      debugPrint('[MealPlan] _checkAndLoadPlan error: $e');
    }
  }

  // If today is outside the plan's date range, snap the selected date to the
  // plan start so the user immediately sees data instead of an empty day.
  void _adjustSelectedDateForPlan(MealPlan plan) {
    final today = DateTime(
        DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final start = DateTime(
        plan.startDate.year, plan.startDate.month, plan.startDate.day);
    final end = DateTime(
        plan.endDate.year, plan.endDate.month, plan.endDate.day);
    if (today.isBefore(start) || today.isAfter(end)) {
      _selectedDate = start;
      _weekStart = _mondayOf(start);
    }
  }

  Future<void> _loadEntriesFor(String planId) async {
    try {
      final list = await _service.getMealEntries(planId);
      debugPrint('[MealPlan] entries loaded: ${list.length}');
      for (final e in list) {
        final dateKey = e.plannedDate.length > 10
            ? e.plannedDate.substring(0, 10)
            : e.plannedDate;
        final type = e.mealType.toUpperCase();
        _entries.putIfAbsent(dateKey, () => {})[type] = e;
        if (e.mealName != null && e.mealCalories != null) {
          _plannedDisplay.putIfAbsent(dateKey, () => {})[type] =
              _MealDisplay(e.mealName!, e.mealCalories!);
        }
      }
    } catch (e) {
      debugPrint('[MealPlan] _loadEntriesFor error: $e');
    }
  }

  DateTime _mondayOf(DateTime d) => d.subtract(Duration(days: d.weekday - 1));

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _slotKey(DateTime d, String type) => '${_dateKey(d)}_$type';

  List<SuggestedMeal> _suggestionsFor(DateTime d, String type) {
    // Don't show a suggestion for a slot the user explicitly deleted
    if (_deletedSlots[_plan?.id]?.contains(_slotKey(d, type)) == true) return [];
    return _suggestions[_dateKey(d)]?[type] ?? [];
  }

  MealPlanEntry? _entryFor(DateTime d, String type) =>
      _entries[_dateKey(d)]?[type];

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
      _plannedDisplay.clear();
      await _loadEntriesFor(plan.id);
      if (!mounted) return;
      setState(() {
        _plan = plan;
        _lastSelectedPlanId = plan.id;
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
      if (mounted) {
        setState(() {
          _entries.putIfAbsent(_dateKey(date), () => {})[mealType] = entry;
          _deletedSlots[_plan!.id]?.remove(_slotKey(date, mealType));
          _plannedDisplay.putIfAbsent(_dateKey(date), () => {})[mealType] =
              _MealDisplay(meal.name, meal.calories);
        });
      }
      await _logService.logMealFromPlan(entry.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Meal logged to nutrition!'),
            backgroundColor: Color(0xFF78B13F),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _addingSlots.remove(key));
    }
  }

  Future<void> _addMealFromRecipe(
      DateTime date, String mealType, _PickerMeal meal) async {
    final key = _slotKey(date, mealType);
    setState(() => _addingSlots.add(key));
    try {
      if (_plan != null) {
        final entry = await _service.addMealEntry(
          planId: _plan!.id,
          mealId: meal.id,
          plannedDate: date,
          mealType: mealType,
        );
        if (mounted) {
          setState(() {
            _entries.putIfAbsent(_dateKey(date), () => {})[mealType] = entry;
            _deletedSlots[_plan!.id]?.remove(_slotKey(date, mealType));
            _plannedDisplay.putIfAbsent(_dateKey(date), () => {})[mealType] =
                _MealDisplay(meal.name, meal.calories);
          });
        }
      } else {
        // No active plan — fall back to regular meal log
        await _logService.logMeal(date: date, mealId: meal.id, mealType: mealType);
        if (!mounted) return;
        setState(() {
          _plannedDisplay.putIfAbsent(_dateKey(date), () => {})[mealType] =
              _MealDisplay(meal.name, meal.calories);
        });
      }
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
      final slot = _slotKey(date, mealType);
      final planId = _plan!.id;
      setState(() {
        _entries[_dateKey(date)]?.remove(mealType);
        _plannedDisplay[_dateKey(date)]?.remove(mealType);
        // Remember this deletion so the suggestion doesn't reappear after returning
        _deletedSlots.putIfAbsent(planId, () => {}).add(slot);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }
  }

  void _removeSuggestion(DateTime date, String mealType) {
    final planId = _plan?.id;
    setState(() {
      _suggestions[_dateKey(date)]?.remove(mealType);
      _plannedDisplay[_dateKey(date)]?.remove(mealType);
      if (planId != null) {
        _deletedSlots.putIfAbsent(planId, () => {}).add(_slotKey(date, mealType));
      }
    });
  }

  Future<void> _logMealDirectly(DateTime date, String mealType) async {
    final entry = _entryFor(date, mealType);
    if (entry == null) return;
    final key = _slotKey(date, mealType);
    setState(() => _addingSlots.add(key));
    try {
      await _logService.logMealFromPlan(entry.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Meal logged to nutrition!'),
          backgroundColor: Color(0xFF78B13F),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _addingSlots.remove(key));
    }
  }

  void _showRecipesPickerSheet(DateTime date, String mealType) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RecipesPickerSheet(
        mealType: _mealLabels[mealType] ?? mealType,
        onPick: (meal) {
          Navigator.pop(context);
          _addMealFromRecipe(date, mealType, meal);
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
          _lastSelectedPlanId = plan.id;
          setState(() => _loading = true);
          try {
            final suggestions = await _service.getSuggestions(plan.id);
            debugPrint('[MealPlan] loaded previous plan ${plan.id}, suggestion keys: ${suggestions.keys.toList()}');
            _entries.clear();
            _plannedDisplay.clear();
            await _loadEntriesFor(plan.id);
            if (!mounted) return;
            _adjustSelectedDateForPlan(plan);
            setState(() {
              _plan = plan;
              _suggestions = suggestions;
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
        onDeleted: (planId) {
          if (_plan?.id == planId) {
            _lastSelectedPlanId = null;
            setState(() {
              _plan = null;
              _entries.clear();
              _plannedDisplay.clear();
              _suggestions = {};
            });
            _checkAndLoadPlan();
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
      "Meals — ${dayNames[_selectedDate.weekday - 1]}, "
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
        final entry = _entryFor(_selectedDate, type);
        final isPlanned = entry != null;
        final isAdding = _addingSlots.contains(_slotKey(_selectedDate, type));
        final suggestions = _suggestionsFor(_selectedDate, type);
        final displayOverride = _plannedDisplay[_dateKey(_selectedDate)]?[type];

        // Planned → show the actual planned meal name; not planned → show suggestion as a hint
        final mealName = isPlanned
            ? (displayOverride?.name ?? entry.mealName)
            : (suggestions.isNotEmpty ? suggestions.first.name : null);
        final mealCalories = isPlanned
            ? (displayOverride?.calories ?? entry.mealCalories)
            : (suggestions.isNotEmpty ? suggestions.first.calories : null);

        return Padding(
          padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
          child: _mealCard(
            type: type,
            mealIndex: i,
            mealName: mealName,
            mealCalories: mealCalories,
            isPlanned: isPlanned,
            isAdding: isAdding,
            onLog: isPlanned
                ? () => _logMealDirectly(_selectedDate, type)
                : suggestions.isNotEmpty
                    ? () => _addMealToSlot(_selectedDate, type, suggestions.first)
                    : () => _showRecipesPickerSheet(_selectedDate, type),
            onDelete: () => _removeEntry(_selectedDate, type),
            onRemoveSuggestion: () => _removeSuggestion(_selectedDate, type),
            onTapCard: !isPlanned
                ? () => _showRecipesPickerSheet(_selectedDate, type)
                : null,
          ),
        );
      }),
    );
  }

  Widget _mealCard({
    required String type,
    required int mealIndex,
    required String? mealName,
    required int? mealCalories,
    required bool isPlanned,
    required bool isAdding,
    VoidCallback? onLog,
    required VoidCallback onDelete,
    VoidCallback? onRemoveSuggestion,
    VoidCallback? onTapCard,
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

    return GestureDetector(
      onTap: onTapCard,
      child: Container(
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
                if (mealName != null) ...[
                  Text(mealName,
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF888888)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  if (mealCalories != null) ...[
                    const SizedBox(height: 2),
                    Text('$mealCalories kcal',
                        style: const TextStyle(
                            fontSize: 12,
                            color: _green,
                            fontWeight: FontWeight.w600)),
                  ],
                ] else
                  const Text('Not Planned',
                      style: TextStyle(fontSize: 12, color: Color(0xFF888888))),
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
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onLog != null)
                  GestureDetector(
                    onTap: onLog,
                    child: SizedBox(
                      width: 32,
                      height: 32,
                      child: CustomPaint(
                        painter: _DashedCirclePainter(
                          color: const Color(0xFFBBBBBB),
                        ),
                        child: const Center(
                          child: Icon(Icons.add,
                              size: 16, color: Color(0xFFAAAAAA)),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: (isPlanned || (mealName != null && onRemoveSuggestion != null))
                      ? () {
                          showModalBottomSheet(
                            context: context,
                            backgroundColor: Colors.transparent,
                            builder: (sheetCtx) => _ActionsSheet(
                              actions: [
                                _SheetAction(
                                  label: 'Delete Meal',
                                  icon: Icons.delete_outline_rounded,
                                  isDestructive: true,
                                  onTap: () {
                                    Navigator.pop(sheetCtx);
                                    if (isPlanned) {
                                      onDelete();
                                    } else {
                                      onRemoveSuggestion?.call();
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        }
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.more_horiz,
                        color: (isPlanned || mealName != null)
                            ? const Color(0xFFAAAAAA)
                            : const Color(0xFFDDDDDD),
                        size: 22),
                  ),
                ),
              ],
            ),
        ],
      ),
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
          if (_plan != null) ...[
            const SizedBox(height: 14),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  _datePill(label: 'Start', date: _plan!.startDate),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Icon(Icons.arrow_forward_rounded,
                        size: 16, color: Color(0xFF888888)),
                  ),
                  _datePill(label: 'End', date: _plan!.endDate),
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
                      '${_plan!.endDate.difference(_plan!.startDate).inDays + 1} days plan',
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
        ],
      ),
    );
  }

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
                  Text('Browse, load, edit or delete your previous plans',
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
  final void Function(String planId)? onDeleted;

  const _PreviousPlansSheet({
    required this.service,
    required this.onPick,
    this.onDeleted,
  });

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
    setState(() { _loading = true; _error = null; });
    try {
      final result = await widget.service.getMealPlans(page: 1, limit: 50);
      final sorted = List<MealPlan>.from(result.plans)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (mounted) setState(() { _plans = sorted; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _deletePlan(MealPlan plan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF5F5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.delete_outline_rounded,
                        color: Colors.red, size: 18),
                  ),
                  const SizedBox(width: 12),
                  const Text('Delete Plan',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1B1B1B))),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Are you sure you want to delete this meal plan? This cannot be undone.',
                style: TextStyle(
                    fontSize: 14, color: Color(0xFF666666), height: 1.5),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx, false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Text('Cancel',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF888888))),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx, true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Text('Delete',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.service.deleteMealPlan(plan.id);
      widget.onDeleted?.call(plan.id);
      if (mounted) _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _editPlan(MealPlan plan) async {
    final nameCtrl = TextEditingController(
        text: plan.name.isNotEmpty ? plan.name : 'New Plan');
    final descCtrl = TextEditingController(text: plan.description);
    DateTime newEndDate = plan.endDate;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => Dialog(
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3FFE4),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.edit_outlined,
                          color: _green, size: 18),
                    ),
                    const SizedBox(width: 12),
                    const Text('Edit Plan',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1B1B1B))),
                  ],
                ),
                const SizedBox(height: 24),
                const Text('Name',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF888888))),
                const SizedBox(height: 8),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    hintText: 'Plan name',
                    filled: true,
                    fillColor: const Color(0xFFF5F7F5),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: _green, width: 1.5),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Description',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF888888))),
                const SizedBox(height: 8),
                TextField(
                  controller: descCtrl,
                  decoration: InputDecoration(
                    hintText: 'Plan description',
                    filled: true,
                    fillColor: const Color(0xFFF5F7F5),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: _green, width: 1.5),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('End Date',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF888888))),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: newEndDate,
                      firstDate:
                          plan.startDate.add(const Duration(days: 1)),
                      lastDate:
                          DateTime.now().add(const Duration(days: 365)),
                      builder: (c, child) => Theme(
                        data: Theme.of(c).copyWith(
                          colorScheme:
                              const ColorScheme.light(primary: _green),
                        ),
                        child: child!,
                      ),
                    );
                    if (picked != null) setDlg(() => newEndDate = picked);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F7F5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined,
                            size: 16, color: _green),
                        const SizedBox(width: 10),
                        Text(
                          '${newEndDate.day}/${newEndDate.month}/${newEndDate.year}',
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1B1B1B)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(ctx, false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F5F5),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Text('Cancel',
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF888888))),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(ctx, true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: _green,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Text('Save',
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.service.updateMealPlan(
        plan.id,
        name: nameCtrl.text.trim(),
        description: descCtrl.text.trim(),
        endDate: newEndDate,
      );
      if (mounted) _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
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
    final displayName = plan.name.isNotEmpty ? plan.name : 'New Plan';

    return GestureDetector(
      onTap: () => widget.onPick(plan),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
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
                    displayName,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1B1B1B)),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${fmt(plan.startDate)} → ${fmt(plan.endDate)}  •  $days days',
                    style: const TextStyle(
                        fontSize: 10, color: Color(0xFF888888)),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  backgroundColor: Colors.transparent,
                  builder: (sheetCtx) => _ActionsSheet(
                    actions: [
                      _SheetAction(
                        label: 'Edit Plan',
                        icon: Icons.edit_outlined,
                        onTap: () {
                          Navigator.pop(sheetCtx);
                          _editPlan(plan);
                        },
                      ),
                      _SheetAction(
                        label: 'Delete Plan',
                        icon: Icons.delete_outline_rounded,
                        isDestructive: true,
                        onTap: () {
                          Navigator.pop(sheetCtx);
                          _deletePlan(plan);
                        },
                      ),
                    ],
                  ),
                );
              },
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(Icons.more_vert,
                    color: Color(0xFFAAAAAA), size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Recipes Picker bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

class _RecipesPickerSheet extends StatefulWidget {
  final String mealType;
  final void Function(_PickerMeal) onPick;

  const _RecipesPickerSheet({
    required this.mealType,
    required this.onPick,
  });

  @override
  State<_RecipesPickerSheet> createState() => _RecipesPickerSheetState();
}

class _RecipesPickerSheetState extends State<_RecipesPickerSheet> {
  static const _green = Color(0xFF78B13F);

  List<_PickerMeal> _meals = [];
  List<_PickerMeal> _filtered = [];
  bool _loading = true;
  String? _error;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadMeals();
    _searchCtrl.addListener(_onSearch);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMeals() async {
    try {
      final uri = Uri.parse('${ApiConstants.baseUrl}/api/meals')
          .replace(queryParameters: {'page': '1', 'limit': '100'});
      final response = await ApiClient.get(uri);
      final body = jsonDecode(response.body);
      if (body is! Map) throw Exception('Unexpected response format');

      // Navigate response: body.data can be a List or a Map with a meals/data key
      final data = body['data'];
      List<dynamic> rawList = const [];
      if (data is List) {
        rawList = data;
      } else if (data is Map) {
        final meals = data['meals'];
        final inner = data['data'];
        if (meals is List) {
          rawList = meals;
        } else if (inner is List) {
          rawList = inner;
        }
      }

      final picked = rawList
          .map(_PickerMeal.tryFromJson)
          .whereType<_PickerMeal>()
          .toList();

      if (mounted) {
        setState(() {
          _meals = picked;
          _filtered = picked;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  void _onSearch() {
    final q = _searchCtrl.text.trim().toLowerCase();
    setState(() {
      _filtered = q.isEmpty
          ? _meals
          : _meals.where((m) => m.name.toLowerCase().contains(q)).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      child: Column(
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
                const Icon(Icons.restaurant_menu_outlined,
                    color: _green, size: 20),
                const SizedBox(width: 8),
                Text('Recipes — ${widget.mealType}',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search recipes...',
                prefixIcon: const Icon(Icons.search, size: 20),
                filled: true,
                fillColor: const Color(0xFFF5F7F5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Expanded(
              child: Center(
                  child: CircularProgressIndicator(color: _green)),
            )
          else if (_error != null)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_error!,
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center),
                ),
              ),
            )
          else if (_filtered.isEmpty)
            const Expanded(
              child: Center(
                child: Text('No recipes found',
                    style: TextStyle(color: Color(0xFF888888))),
              ),
            )
          else
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                itemCount: _filtered.length,
                separatorBuilder: (_, i) => const SizedBox(height: 10),
                itemBuilder: (ctx, i) => _recipeTile(_filtered[i]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _recipeTile(_PickerMeal meal) {
    return GestureDetector(
      onTap: () => widget.onPick(meal),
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
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFF3FFE4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.restaurant_outlined,
                  color: _green, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(meal.name,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1B1B1B)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    children: [
                      _chip('${meal.calories} kcal',
                          const Color(0xFF555555)),
                      _chip('P ${meal.protein}g', Colors.blue),
                      _chip('C ${meal.carbs}g', Colors.orange),
                      _chip('F ${meal.fat}g', Colors.redAccent),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: const Color(0xFFF3FFE4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.add, color: _green, size: 18),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String text, Color color) {
    return Text(text,
        style: TextStyle(
            fontSize: 11, color: color, fontWeight: FontWeight.w600));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Reusable actions bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

class _SheetAction {
  final String label;
  final IconData icon;
  final bool isDestructive;
  final VoidCallback onTap;

  const _SheetAction({
    required this.label,
    required this.icon,
    this.isDestructive = false,
    required this.onTap,
  });
}

class _ActionsSheet extends StatelessWidget {
  final List<_SheetAction> actions;

  const _ActionsSheet({required this.actions});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, 20 + MediaQuery.of(context).padding.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE0E0E0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          ...actions.map(_tile),
        ],
      ),
    );
  }

  Widget _tile(_SheetAction action) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: action.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            color: action.isDestructive
                ? const Color(0xFFFFF5F5)
                : const Color(0xFFF5F5F5),
            borderRadius: BorderRadius.circular(16),
            border: action.isDestructive
                ? Border.all(color: const Color(0xFFFFCDD2))
                : null,
          ),
          child: Row(
            children: [
              Text(
                action.label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: action.isDestructive
                      ? Colors.red
                      : const Color(0xFF1B1B1B),
                ),
              ),
              const Spacer(),
              Icon(
                action.icon,
                color: action.isDestructive
                    ? Colors.red
                    : const Color(0xFF444444),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
