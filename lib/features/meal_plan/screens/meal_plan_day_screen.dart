import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/api_constants.dart';
import '../models/meal_plan_model.dart';
import '../services/meal_plan_service.dart';
import '../../nutration/services/goals_service.dart';
import '../../Log/services/log_service.dart';

class MealPlanDayScreen extends StatefulWidget {
  final MealPlan plan;
  final MealPlanSuggestions suggestions;

  const MealPlanDayScreen({
    super.key,
    required this.plan,
    required this.suggestions,
  });

  @override
  State<MealPlanDayScreen> createState() => _MealPlanDayScreenState();
}

class _MealPlanDayScreenState extends State<MealPlanDayScreen> {
  static const _green = Color(0xFF72AA12);

  final _service = MealPlanService();
  final _goalsService = GoalsService();
  final _logService = LogService();

  late DateTime _selectedDate;
  late DateTime _weekStart; // Monday of visible week

  // planId -> date key -> mealType -> entry
  final Map<String, Map<String, MealPlanEntry>> _entries = {};
  // tracks loading state per slot key ("date_TYPE")
  final Set<String> _addingSlots = {};

  UserGoals? _goals;

  static const _mealOrder = ['BREAKFAST', 'LUNCH', 'DINNER', 'SNACK'];
  static const _mealTimes = {
    'BREAKFAST': '08:00',
    'LUNCH': '13:00',
    'DINNER': '19:00',
    'SNACK': '16:00',
  };
  static const _mealLabels = {
    'BREAKFAST': 'Breakfast',
    'LUNCH': 'Lunch',
    'DINNER': 'Dinner',
    'SNACK': 'Snack',
  };
  static const _mealIcons = {
    'BREAKFAST': Icons.wb_sunny_outlined,
    'LUNCH': Icons.lunch_dining_outlined,
    'DINNER': Icons.nightlight_outlined,
    'SNACK': Icons.apple_outlined,
  };

  @override
  void initState() {
    super.initState();
    _selectedDate = _clampToRange(DateTime.now());
    _weekStart = _mondayOf(_selectedDate);
    _goalsService.getGoals().then((g) {
      if (mounted) setState(() => _goals = g);
    });
  }

  DateTime _clampToRange(DateTime d) {
    final start = widget.plan.startDate;
    final end = widget.plan.endDate;
    if (d.isBefore(start)) return start;
    if (d.isAfter(end)) return end;
    return d;
  }

  DateTime _mondayOf(DateTime d) {
    return d.subtract(Duration(days: d.weekday - 1));
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _slotKey(DateTime d, String type) => '${_dateKey(d)}_$type';

  List<SuggestedMeal> _suggestionsFor(DateTime d, String type) {
    return widget.suggestions[_dateKey(d)]?[type] ?? [];
  }

  MealPlanEntry? _entryFor(DateTime d, String type) =>
      _entries[_dateKey(d)]?[type];

  Future<void> _addMealToSlot(DateTime date, String mealType, SuggestedMeal meal) async {
    final key = _slotKey(date, mealType);
    setState(() => _addingSlots.add(key));
    try {
      final entry = await _service.addMealEntry(
        planId: widget.plan.id,
        mealId: meal.id,
        plannedDate: date,
        mealType: mealType,
      );
      // Log meal from the plan entry
      await _logService.logMealFromPlan(entry.id, date);
      if (!mounted) return;
      setState(() {
        _entries.putIfAbsent(_dateKey(date), () => {})[mealType] = entry;
      });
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
    if (entry == null) return;
    try {
      await _service.deleteMealEntry(planId: widget.plan.id, entryId: entry.id);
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
    if (list.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No suggestions available for this slot.')),
      );
      return;
    }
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

  @override
  Widget build(BuildContext context) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final selMonth = months[_selectedDate.month - 1];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Meal Plan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text(
              widget.plan.description,
              style: const TextStyle(fontSize: 12, color: Color(0xFF888888)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Calendar strip ──────────────────────────────────────────────
          _calendarStrip(months, dayNames, selMonth),
          const Divider(height: 1, color: Color(0xFFEEEEEE)),

          // ── Scrollable body ─────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _dailyTargetCard(),
                  const SizedBox(height: 24),
                  Text(
                    "Today's Meals — ${dayNames[_selectedDate.weekday - 1]}, "
                    '${_selectedDate.day} $selMonth',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1B1B1B),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _mealsTimeline(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Calendar strip ──────────────────────────────────────────────────────

  Widget _calendarStrip(List<String> months, List<String> dayNames, String selMonth) {
    final weekDays = List.generate(7, (i) => _weekStart.add(Duration(days: i)));
    final headerMonth = months[_weekStart.month - 1];
    final headerYear = _weekStart.year;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      child: Column(
        children: [
          // Month / year row with arrows
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => setState(() {
                  _weekStart = _weekStart.subtract(const Duration(days: 7));
                  _selectedDate = _clampToRange(_weekStart.add(const Duration(days: 3)));
                }),
                child: const Icon(Icons.chevron_left_rounded, size: 26, color: Color(0xFF555555)),
              ),
              Row(
                children: [
                  const Icon(Icons.calendar_month_outlined, size: 16, color: Color(0xFF555555)),
                  const SizedBox(width: 6),
                  Text(
                    '$headerMonth $headerYear',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => setState(() {
                  _weekStart = _weekStart.add(const Duration(days: 7));
                  _selectedDate = _clampToRange(_weekStart.add(const Duration(days: 3)));
                }),
                child: const Icon(Icons.chevron_right_rounded, size: 26, color: Color(0xFF555555)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Day labels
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
          // Date numbers
          Row(
            children: weekDays.map((day) {
              final isSelected = day.year == _selectedDate.year &&
                  day.month == _selectedDate.month &&
                  day.day == _selectedDate.day;
              final inRange = !day.isBefore(widget.plan.startDate) &&
                  !day.isAfter(widget.plan.endDate);
              return Expanded(
                child: GestureDetector(
                  onTap: inRange ? () => setState(() => _selectedDate = day) : null,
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
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                            color: isSelected
                                ? Colors.white
                                : inRange
                                    ? const Color(0xFF1B1B1B)
                                    : const Color(0xFFCCCCCC),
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

  // ── Daily Target Card ───────────────────────────────────────────────────

  Widget _dailyTargetCard() {
    final kcal = _goals?.calorieGoal ?? 0;
    final protein = _goals?.proteinGoal?.toInt() ?? 0;
    final carbs = _goals?.carbGoal?.toInt() ?? 0;
    final fat = _goals?.fatGoal?.toInt() ?? 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF72AA12), Color(0xFF0D3B23)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daily Target',
            style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
          ),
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
                  height: 1,
                ),
              ),
              if (kcal > 0)
                const Padding(
                  padding: EdgeInsets.only(bottom: 4, left: 4),
                  child: Text('kcal', style: TextStyle(color: Colors.white70, fontSize: 14)),
                ),
              const Spacer(),
              // Macros column
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _macroRow('Protein', protein),
                  const SizedBox(height: 4),
                  _macroRow('Carbs', carbs),
                  const SizedBox(height: 4),
                  _macroRow('Fats', fat),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macroRow(String label, int value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        const SizedBox(width: 8),
        Text(
          value > 0 ? '$value' : '—',
          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  // ── Meals Timeline ──────────────────────────────────────────────────────

  Widget _mealsTimeline() {
    return Column(
      children: List.generate(_mealOrder.length, (i) {
        final type = _mealOrder[i];
        final isLast = i == _mealOrder.length - 1;
        final suggestions = _suggestionsFor(_selectedDate, type);
        final entry = _entryFor(_selectedDate, type);
        final isPlanned = entry != null;
        final meal = suggestions.isNotEmpty ? suggestions.first : null;
        final slotKey = _slotKey(_selectedDate, type);
        final isAdding = _addingSlots.contains(slotKey);

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Time + timeline
              SizedBox(
                width: 52,
                child: Column(
                  children: [
                    Text(
                      isPlanned || meal != null ? (_mealTimes[type] ?? '00:00') : '00:00',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF888888), fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: isPlanned ? _green : const Color(0xFFCCCCCC),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: const Color(0xFFE0E0E0),
                          margin: const EdgeInsets.only(top: 2),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Meal card
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
                  child: _mealSlotCard(
                    type: type,
                    meal: meal,
                    isPlanned: isPlanned,
                    isAdding: isAdding,
                    onAdd: () => _showSuggestionsSheet(_selectedDate, type),
                    onRemove: () => _removeEntry(_selectedDate, type),
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _mealSlotCard({
    required String type,
    required SuggestedMeal? meal,
    required bool isPlanned,
    required bool isAdding,
    required VoidCallback onAdd,
    required VoidCallback onRemove,
  }) {
    final label = _mealLabels[type] ?? type;

    if (meal == null) {
      // No suggestions at all for this slot
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEEEEEE)),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFF3FFE4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(_mealIcons[type], color: const Color(0xFFBBBBBB), size: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1B1B1B))),
                  const SizedBox(height: 2),
                  const Text('Not Planned', style: TextStyle(fontSize: 12, color: Color(0xFF888888))),
                ],
              ),
            ),
            GestureDetector(
              onTap: onAdd,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFCCCCCC), width: 1.5, strokeAlign: BorderSide.strokeAlignOutside),
                ),
                child: const Icon(Icons.add, color: Color(0xFFAAAAAA), size: 20),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPlanned ? const Color(0xFFD4EDBA) : const Color(0xFFEEEEEE),
        ),
      ),
      child: Row(
        children: [
          // Meal image / emoji / icon
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 52,
              height: 52,
              color: const Color(0xFFF3FFE4),
              child: meal.imageUrl != null && meal.imageUrl!.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: meal.imageUrl!,
                      cacheKey: ApiConstants.imageCacheKey(meal.imageUrl!),
                      fit: BoxFit.cover,
                      placeholder: (ctx, url) => Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: _green),
                        ),
                      ),
                      errorWidget: (ctx, url, e) => Icon(_mealIcons[type], color: _green, size: 26),
                    )
                  : meal.emoji != null && meal.emoji!.isNotEmpty
                      ? Center(child: Text(meal.emoji!, style: const TextStyle(fontSize: 26)))
                      : Icon(_mealIcons[type], color: _green, size: 26),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF888888), fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(
                  meal.name,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1B1B1B)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  '${meal.calories} kcal',
                  style: const TextStyle(fontSize: 12, color: _green, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isAdding)
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2, color: _green),
            )
          else if (isPlanned)
            GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3FFE4),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded, color: _green, size: 18),
              ),
            )
          else
            GestureDetector(
              onTap: onAdd,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFCCCCCC), width: 1.5),
                ),
                child: const Icon(Icons.add, color: Color(0xFFAAAAAA), size: 18),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Suggestions Bottom Sheet ─────────────────────────────────────────────────

class _SuggestionsSheet extends StatelessWidget {
  final String mealType;
  final List<SuggestedMeal> suggestions;
  final void Function(SuggestedMeal) onPick;

  const _SuggestionsSheet({
    required this.mealType,
    required this.suggestions,
    required this.onPick,
  });

  static const _green = Color(0xFF72AA12);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF5F7F5),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(width: 36, height: 4, decoration: BoxDecoration(color: const Color(0xFFDDDDDD), borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, color: _green, size: 18),
                const SizedBox(width: 8),
                Text(
                  'AI Suggestions — $mealType',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.5),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              itemCount: suggestions.length,
              separatorBuilder: (ctx, i) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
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
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            width: 44,
                            height: 44,
                            color: const Color(0xFFF3FFE4),
                            child: m.imageUrl != null && m.imageUrl!.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: m.imageUrl!,
                                    cacheKey: ApiConstants.imageCacheKey(m.imageUrl!),
                                    fit: BoxFit.cover,
                                    placeholder: (ctx, url) => const Center(
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: _green),
                                      ),
                                    ),
                                    errorWidget: (ctx, url, e) =>
                                        const Icon(Icons.restaurant, color: _green, size: 22),
                                  )
                                : m.emoji != null && m.emoji!.isNotEmpty
                                    ? Center(child: Text(m.emoji!, style: const TextStyle(fontSize: 22)))
                                    : const Icon(Icons.restaurant, color: _green, size: 22),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.name,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1B1B1B))),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  _macroChip('${m.calories} kcal', const Color(0xFF1B1B1B)),
                                  const SizedBox(width: 6),
                                  _macroChip('P ${m.proteinGrams.toInt()}g', Colors.blue),
                                  const SizedBox(width: 6),
                                  _macroChip('C ${m.carbGrams.toInt()}g', Colors.orange),
                                  const SizedBox(width: 6),
                                  _macroChip('F ${m.fatGrams.toInt()}g', Colors.redAccent),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.timer_outlined, size: 12, color: Color(0xFF888888)),
                                  const SizedBox(width: 3),
                                  Text('${m.estimatedTimeMin} min',
                                      style: const TextStyle(fontSize: 11, color: Color(0xFF888888))),
                                  const SizedBox(width: 8),
                                  Text('${m.servingSize.toInt()} ${m.servingUnit}',
                                      style: const TextStyle(fontSize: 11, color: Color(0xFF888888))),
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
                          child: const Icon(Icons.add, color: _green, size: 20),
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

  Widget _macroChip(String text, Color color) {
    return Text(text, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600));
  }
}
