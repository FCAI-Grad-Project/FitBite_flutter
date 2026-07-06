import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../Log/models/food_item.dart';
import '../../Log/services/ingredient_service.dart';
import '../../Log/services/log_service.dart';
import '../models/nutrition_model.dart';
import '../services/goals_service.dart';
import 'date_picker_modal.dart';

class SeeNutritionScreen extends StatefulWidget {
  final DateTime initialDate;
  const SeeNutritionScreen({super.key, required this.initialDate});

  @override
  State<SeeNutritionScreen> createState() => _SeeNutritionScreenState();
}

class _SeeNutritionScreenState extends State<SeeNutritionScreen> {
  late DateTime _date;
  bool _loading = false;

  final _logService = LogService();
  final _goalsService = GoalsService();

  int _calGoal = 2000;
  double _proteinGoal = 0;
  double _fatGoal = 0;
  double _carbGoal = 0;

  final Map<MealType, List<FoodItem>> _mealItems = {
    MealType.breakfast: [],
    MealType.lunch: [],
    MealType.dinner: [],
    MealType.snacks: [],
  };

  final Map<MealType, List<_MealLog>> _mealLogs = {
    MealType.breakfast: [],
    MealType.lunch: [],
    MealType.dinner: [],
    MealType.snacks: [],
  };

  List<FoodItem> get _allItems => _mealItems.values.expand((l) => l).toList();

  // scaledKcal/etc. treat their argument as grams — quantity alone is only
  // correct when unit == 'g', so every item goes through gramsFor first.
  int get _totalCal {
    final ingCal = _allItems.fold(0, (s, f) => s + f.scaledKcal(f.gramsFor(f.quantity, f.unit) ?? f.quantity).toInt());
    final mealCal = _mealLogs.values.expand((l) => l).fold(0.0, (s, m) => s + m.kcal);
    return ingCal + mealCal.toInt();
  }

  double get _totalProtein =>
      _allItems.fold(0.0, (s, f) => s + f.scaledProtein(f.gramsFor(f.quantity, f.unit) ?? f.quantity)) +
      _mealLogs.values.expand((l) => l).fold(0.0, (s, m) => s + m.protein);

  double get _totalFat =>
      _allItems.fold(0.0, (s, f) => s + f.scaledFat(f.gramsFor(f.quantity, f.unit) ?? f.quantity)) +
      _mealLogs.values.expand((l) => l).fold(0.0, (s, m) => s + m.fat);

  double get _totalCarb =>
      _allItems.fold(0.0, (s, f) => s + f.scaledCarbs(f.gramsFor(f.quantity, f.unit) ?? f.quantity)) +
      _mealLogs.values.expand((l) => l).fold(0.0, (s, m) => s + m.carb);

  int _mealCal(MealType t) =>
      _mealItems[t]!.fold(0, (s, f) => s + f.scaledKcal(f.gramsFor(f.quantity, f.unit) ?? f.quantity).toInt()) +
      _mealLogs[t]!.fold(0.0, (s, m) => s + m.kcal).toInt();

  double _mealProtein(MealType t) =>
      _mealItems[t]!.fold(0.0, (s, f) => s + f.scaledProtein(f.gramsFor(f.quantity, f.unit) ?? f.quantity)) +
      _mealLogs[t]!.fold(0.0, (s, m) => s + m.protein);

  double _mealCarb(MealType t) =>
      _mealItems[t]!.fold(0.0, (s, f) => s + f.scaledCarbs(f.gramsFor(f.quantity, f.unit) ?? f.quantity)) +
      _mealLogs[t]!.fold(0.0, (s, m) => s + m.carb);

  double _mealFat(MealType t) =>
      _mealItems[t]!.fold(0.0, (s, f) => s + f.scaledFat(f.gramsFor(f.quantity, f.unit) ?? f.quantity)) +
      _mealLogs[t]!.fold(0.0, (s, m) => s + m.fat);

  @override
  void initState() {
    super.initState();
    _date = widget.initialDate;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _goalsService.getGoals(),
        _logService.getLogByDate(_date),
      ]);

      final goals = results[0] as UserGoals?;
      final log = results[1] as Map<String, dynamic>;

      int calGoal = goals?.calorieGoal ?? 0;
      double protGoal = goals?.proteinGoal ?? 0;
      double fatGoal = goals?.fatGoal ?? 0;
      double carbGoal = goals?.carbGoal ?? 0;

      if (calGoal == 0 && (goals?.tdeeEstimate ?? 0) > 0) {
        calGoal = (goals!.tdeeEstimate! + _goalOffset(goals.goalType)).clamp(1200.0, 5000.0).round();
      }
      if (calGoal == 0) calGoal = 2000;
      if (protGoal == 0) protGoal = calGoal * 0.30 / 4;
      if (fatGoal == 0) fatGoal = calGoal * 0.25 / 9;
      if (carbGoal == 0) carbGoal = calGoal * 0.45 / 4;

      final newItems = {
        MealType.breakfast: <FoodItem>[],
        MealType.lunch: <FoodItem>[],
        MealType.dinner: <FoodItem>[],
        MealType.snacks: <FoodItem>[],
      };

      final rawIng = log['ingredient_logs'] ?? log['ingredientLogs'] ?? log['log_ingredients'] ?? log['ingredients'] ?? log['history'];
      final ingredients = rawIng is List ? rawIng : <dynamic>[];

      for (final entry in ingredients) {
        final e = entry as Map<String, dynamic>;
        final rawI = e['ingredient'];
        final ing = rawI is Map ? Map<String, dynamic>.from(rawI) : <String, dynamic>{};
        final ingredientId = ing['id']?.toString() ?? e['ingredient_id']?.toString() ?? e['ingredientId']?.toString() ?? '';
        var name = (ing['name'] ?? e['name'] ?? '') as String;
        var kcal100 = (ing['calories_per_100g'] ?? ing['caloriesPer100g'] ?? e['calories_per_100g'] ?? 0).toDouble();
        var carb100 = (ing['carbs_per_100g'] ?? ing['carbsPer100g'] ?? e['carbs_per_100g'] ?? 0).toDouble();
        var prot100 = (ing['protein_per_100g'] ?? ing['proteinPer100g'] ?? e['protein_per_100g'] ?? 0).toDouble();
        var fat100 = (ing['fat_per_100g'] ?? ing['fatPer100g'] ?? e['fat_per_100g'] ?? 0).toDouble();
        final unit = (e['unit'] ?? 'g') as String;
        final qty = (e['quantity'] ?? 100).toDouble();
        final mealType = _parseMealType((e['type'] ?? e['meal_type'] ?? e['mealType'] ?? 'BREAKFAST') as String);
        var portions = <Portion>[];

        // A unit like "pcs" can't be converted to grams without the
        // ingredient's portions — otherwise gramsFor() falls back to
        // treating quantity as grams, wildly undercounting the total.
        if ((name.isEmpty || !massUnitToGrams.containsKey(unit)) && ingredientId.isNotEmpty) {
          try {
            final f = await IngredientService().getIngredientById(ingredientId);
            name = f.name;
            kcal100 = f.kcalPer100;
            carb100 = f.carbsPer100;
            prot100 = f.proteinPer100;
            fat100 = f.fatPer100;
            portions = f.portions;
          } catch (_) {}
        }

        newItems[mealType]!.add(FoodItem(
          id: ingredientId,
          name: name,
          kcalPer100: kcal100,
          carbsPer100: carb100,
          proteinPer100: prot100,
          fatPer100: fat100,
          unit: unit,
          quantity: qty,
          portions: portions,
          isAdded: true,
        ));
      }

      final newLogs = {
        MealType.breakfast: <_MealLog>[],
        MealType.lunch: <_MealLog>[],
        MealType.dinner: <_MealLog>[],
        MealType.snacks: <_MealLog>[],
      };

      final rawMeals = _extractList(log, ['meal_logs', 'meals']);
      final seen = <String>{};
      for (final e in rawMeals) {
        final id = e['id']?.toString() ?? '';
        if (id.isNotEmpty && !seen.add(id)) continue;
        final meal = e['meal'] as Map<String, dynamic>? ?? {};
        final mealType = _parseMealType((e['type'] ?? e['meal_type'] ?? e['mealType'] ?? 'BREAKFAST') as String);
        newLogs[mealType]!.add(_MealLog(
          baseCalories: (meal['total_calories'] ?? meal['totalCalories'] ?? e['total_calories'] ?? 0).toDouble(),
          baseProtein: (meal['protein_grams'] ?? meal['proteinGrams'] ?? 0).toDouble(),
          baseCarbs: (meal['carb_grams'] ?? meal['carbGrams'] ?? 0).toDouble(),
          baseFat: (meal['fat_grams'] ?? meal['fatGrams'] ?? 0).toDouble(),
          portionMultiplier: (e['portion_multiplier'] ?? e['portionMultiplier'] ?? 1.0).toDouble(),
        ));
      }

      if (!mounted) return;
      setState(() {
        _calGoal = calGoal;
        _proteinGoal = protGoal;
        _fatGoal = fatGoal;
        _carbGoal = carbGoal;
        for (final t in MealType.values) {
          _mealItems[t] = newItems[t]!;
          _mealLogs[t] = newLogs[t]!;
        }
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> _extractList(Map<String, dynamic> log, List<String> keys) {
    for (final k in keys) {
      final v = log[k];
      if (v is List) return v.cast<Map<String, dynamic>>();
    }
    return [];
  }

  double _goalOffset(String goalType) {
    switch (goalType.toUpperCase()) {
      case 'LOSE_WEIGHT': return -400;
      case 'GAIN_MUSCLE':
      case 'GAIN_WEIGHT': return 400;
      default: return 0;
    }
  }

  MealType _parseMealType(String type) {
    switch (type.toUpperCase()) {
      case 'LUNCH': return MealType.lunch;
      case 'DINNER': return MealType.dinner;
      case 'SNACK':
      case 'SNACKS': return MealType.snacks;
      default: return MealType.breakfast;
    }
  }

  Future<void> _pickDate() async {
    await DatePickerModal.show(
      context,
      selectedDate: _date,
      onDateSelected: (picked) {
        setState(() => _date = picked);
        _loadData();
      },
    );
  }

  String _formatDate(DateTime d) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year}';
  }

  String _fmtNum(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1A1A1A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Nutrition Details',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1A1A1A),
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month, color: Color(0xFF8BC53F)),
            onPressed: _pickDate,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF8BC53F)))
          : RefreshIndicator(
              onRefresh: _loadData,
              color: const Color(0xFF8BC53F),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDateNav(),
                    const SizedBox(height: 14),
                    _buildCalorieCard(),
                    const SizedBox(height: 14),
                    _buildMacroCard(),
                    const SizedBox(height: 14),
                    _buildMealsCard(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildDateNav() {
    final isToday = _date.year == DateTime.now().year &&
        _date.month == DateTime.now().month &&
        _date.day == DateTime.now().day;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        GestureDetector(
          onTap: () {
            setState(() => _date = _date.subtract(const Duration(days: 1)));
            _loadData();
          },
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE8EDE8)),
            ),
            child: const Icon(Icons.chevron_left, color: Color(0xFF1A1A1A), size: 22),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calendar_today_outlined, size: 15, color: Color(0xFF8BC53F)),
            const SizedBox(width: 6),
            Text(
              _formatDate(_date),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ],
        ),
        GestureDetector(
          onTap: () {
            if (!isToday) {
              setState(() => _date = _date.add(const Duration(days: 1)));
              _loadData();
            }
          },
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE8EDE8)),
            ),
            child: Icon(
              Icons.chevron_right,
              color: isToday ? const Color(0xFFCCCCCC) : const Color(0xFF1A1A1A),
              size: 22,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCalorieCard() {
    final remaining = _calGoal - _totalCal;
    final progress = (_calGoal > 0 ? _totalCal / _calGoal : 0.0).clamp(0.0, 1.0);
    final isBalanced = remaining >= 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 18,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: SizedBox(
                    width: 120,
                    height: 120,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: const Size(120, 120),
                          painter: _ArcPainter(
                            progress: progress,
                            color: isBalanced ? const Color(0xFF8BC53F) : const Color(0xFFFF5252),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${remaining.abs()}',
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1A1A1A),
                                height: 1.1,
                              ),
                            ),
                            Text(
                              isBalanced ? 'kcal remaining' : 'kcal over',
                              style: TextStyle(
                                fontSize: 10,
                                color: isBalanced ? const Color(0xFF888888) : const Color(0xFFFF5252),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${_fmtNum(_calGoal)} kcal goal',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF888888),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      isBalanced ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
                      size: 16,
                      color: isBalanced ? const Color(0xFF8BC53F) : const Color(0xFFFF8F00),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        isBalanced ? 'Great balance today!' : 'Calorie goal exceeded',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isBalanced ? const Color(0xFF8BC53F) : const Color(0xFFFF8F00),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              'assets/images/see_nutrations.png',
              width: 100,
              height: 100,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3FFE4),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.restaurant, color: Color(0xFF8BC53F), size: 40),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMacroCard() {
    final totalKcal = _totalCal > 0 ? _totalCal.toDouble() : 1.0;
    final protKcalPct = (_totalProtein * 4 / totalKcal * 100).round();
    final carbKcalPct = (_totalCarb * 4 / totalKcal * 100).round();
    final fatKcalPct = (_totalFat * 9 / totalKcal * 100).round();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 18,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Macronutrient Distribution',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              GestureDetector(
                onTap: _loadData,
                child: const Icon(Icons.sync_rounded, color: Color(0xFF8BC53F), size: 20),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _macroDistRow(
            label: 'Protein',
            color: const Color(0xFF8BC53F),
            grams: _totalProtein,
            pct: protKcalPct,
            goalRange: 'Goal: 25-35%',
            barProgress: _proteinGoal > 0 ? (_totalProtein / _proteinGoal).clamp(0.0, 1.0) : 0.0,
          ),
          const SizedBox(height: 12),
          _macroDistRow(
            label: 'Carbs',
            color: const Color(0xFFFF8F00),
            grams: _totalCarb,
            pct: carbKcalPct,
            goalRange: 'Goal: 40-50%',
            barProgress: _carbGoal > 0 ? (_totalCarb / _carbGoal).clamp(0.0, 1.0) : 0.0,
          ),
          const SizedBox(height: 12),
          _macroDistRow(
            label: 'Fats',
            color: const Color(0xFF9C27B0),
            grams: _totalFat,
            pct: fatKcalPct,
            goalRange: 'Goal: 20-35%',
            barProgress: _fatGoal > 0 ? (_totalFat / _fatGoal).clamp(0.0, 1.0) : 0.0,
          ),
        ],
      ),
    );
  }

  Widget _macroDistRow({
    required String label,
    required Color color,
    required double grams,
    required int pct,
    required String goalRange,
    required double barProgress,
  }) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 52,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Color(0xFF444444),
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: barProgress,
              backgroundColor: const Color(0xFFEEEEEE),
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 6,
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 32,
          child: Text(
            '$pct%',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A1A1A),
            ),
            textAlign: TextAlign.right,
          ),
        ),
        const SizedBox(width: 4),
        SizedBox(
          width: 38,
          child: Text(
            '${grams.round()}g',
            style: const TextStyle(fontSize: 12, color: Color(0xFF888888)),
            textAlign: TextAlign.right,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          goalRange,
          style: const TextStyle(fontSize: 11, color: Color(0xFF888888)),
        ),
      ],
    );
  }

  Widget _buildMealsCard() {
    const mealDefs = [
      (MealType.breakfast, 'Breakfast', '08:00', Color(0xFFFF8F00), Icons.wb_sunny_rounded),
      (MealType.lunch, 'Lunch', '13:00', Color(0xFF8BC53F), Icons.restaurant_rounded),
      (MealType.dinner, 'Dinner', '18:30', Color(0xFF1565C0), Icons.nights_stay_rounded),
      (MealType.snacks, 'Snacks', '21:00', Color(0xFFE91E63), Icons.favorite_rounded),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 18,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Today's Meals",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              GestureDetector(
                onTap: _showWeeklyOverview,
                child: const Row(
                  children: [
                    Text(
                      'View full breakdown',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF8BC53F),
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(Icons.arrow_forward_ios_rounded, size: 10, color: Color(0xFF8BC53F)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ...List.generate(mealDefs.length, (i) {
            final (type, name, time, color, icon) = mealDefs[i];
            final isLast = i == mealDefs.length - 1;
            return _mealTimelineRow(
              time: time,
              name: name,
              kcal: _mealCal(type),
              protein: _mealProtein(type),
              carb: _mealCarb(type),
              fat: _mealFat(type),
              color: color,
              icon: icon,
              isLast: isLast,
            );
          }),
        ],
      ),
    );
  }

  Widget _mealTimelineRow({
    required String time,
    required String name,
    required int kcal,
    required double protein,
    required double carb,
    required double fat,
    required Color color,
    required IconData icon,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time label
          SizedBox(
            width: 44,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                time,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF888888),
                ),
              ),
            ),
          ),
          // Timeline dot + line
          Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 1.5),
                ),
                child: Icon(icon, size: 15, color: color),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 1.5,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: const Color(0xFFDDDDDD),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          // Meal info card
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAFA),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFEEEEEE)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                        Text(
                          '$kcal kcal',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF444444),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _chip('P', protein, const Color(0xFF8BC53F)),
                        const SizedBox(width: 12),
                        _chip('C', carb, const Color(0xFFFF8F00)),
                        const SizedBox(width: 12),
                        _chip('F', fat, const Color(0xFF9C27B0)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showWeeklyOverview() {
    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (ctx) => _WeeklyOverviewDialog(
        date: _date,
        calGoal: _calGoal,
        logService: _logService,
      ),
    );
  }

  Widget _chip(String label, double grams, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label:',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
        ),
        const SizedBox(width: 3),
        Text(
          '${grams.round()}g',
          style: const TextStyle(fontSize: 11, color: Color(0xFF444444)),
        ),
      ],
    );
  }
}

class _MealLog {
  final double baseCalories;
  final double baseProtein;
  final double baseCarbs;
  final double baseFat;
  final double portionMultiplier;

  const _MealLog({
    required this.baseCalories,
    required this.baseProtein,
    required this.baseCarbs,
    required this.baseFat,
    required this.portionMultiplier,
  });

  double get kcal {
    final fromMacros = (baseProtein * 4 + baseCarbs * 4 + baseFat * 9) * portionMultiplier;
    return fromMacros > 0 ? fromMacros : baseCalories * portionMultiplier;
  }

  double get protein => baseProtein * portionMultiplier;
  double get carb => baseCarbs * portionMultiplier;
  double get fat => baseFat * portionMultiplier;
}

class _ArcPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _ArcPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;
    const strokeWidth = 10.0;
    const startAngle = -math.pi * 0.75;
    const sweepAngle = math.pi * 1.5;

    final bgPaint = Paint()
      ..color = const Color(0xFFEEEEEE)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      bgPaint,
    );

    if (progress > 0) {
      final fgPaint = Paint()
        ..color = color
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle * progress,
        false,
        fgPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.progress != progress || old.color != color;
}

// ── Weekly Overview Dialog ────────────────────────────────────────────────────

class _WeeklyOverviewDialog extends StatefulWidget {
  final DateTime date;
  final int calGoal;
  final LogService logService;

  const _WeeklyOverviewDialog({
    required this.date,
    required this.calGoal,
    required this.logService,
  });

  @override
  State<_WeeklyOverviewDialog> createState() => _WeeklyOverviewDialogState();
}

class _WeeklyOverviewDialogState extends State<_WeeklyOverviewDialog> {
  static const _green = Color(0xFF8BC53F);
  bool _loading = true;
  List<int> _weekCals = List.filled(7, 0);

  @override
  void initState() {
    super.initState();
    _loadWeekData();
  }

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _loadWeekData() async {
    final monday = widget.date.subtract(Duration(days: widget.date.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    try {
      final logs = await widget.logService.getLogs(
        startDate: monday,
        endDate: sunday,
        limit: 7,
      );
      final calsByDate = <String, int>{};
      for (final log in logs) {
        String? dateStr;
        for (final key in ['date', 'log_date', 'recorded_at', 'day']) {
          final v = log[key]?.toString();
          if (v != null && v.length >= 10) { dateStr = v.substring(0, 10); break; }
        }
        if (dateStr == null) {
          final raw = log['created_at']?.toString();
          if (raw != null && raw.length >= 10) {
            try { dateStr = _fmt(DateTime.parse(raw).toLocal()); } catch (_) {}
          }
        }
        if (dateStr != null) {
          final total = log['total_calories'] ?? log['calories'] ?? log['totalCalories'];
          if (total is num && total > 0) calsByDate[dateStr] = total.toInt();
        }
      }
      final weekCals = List.generate(
        7, (i) => calsByDate[_fmt(monday.add(Duration(days: i)))] ?? 0,
      );
      if (mounted) setState(() { _weekCals = weekCals; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  int get _avgCals {
    final nonZero = _weekCals.where((c) => c > 0).toList();
    if (nonZero.isEmpty) return 0;
    return nonZero.reduce((a, b) => a + b) ~/ nonZero.length;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 60),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3FFE4),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.bar_chart_rounded, color: _green, size: 22),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Weekly Overview',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A)),
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.close, color: Color(0xFF888888), size: 22),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Stat cards
            Row(
              children: [
                Expanded(child: _statCard(
                  icon: Icons.local_fire_department,
                  label: 'Avg. Calories',
                  value: _loading ? '—' : '$_avgCals kcal',
                )),
                const SizedBox(width: 12),
                Expanded(child: _statCard(
                  icon: Icons.bolt_rounded,
                  label: 'Goal',
                  value: '${widget.calGoal} kcal/day',
                )),
              ],
            ),
            const SizedBox(height: 20),
            // Bar chart
            SizedBox(
              height: 200,
              width: double.infinity,
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: _green))
                  : CustomPaint(
                      painter: _BarChartPainter(weekCals: _weekCals),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard({required IconData icon, required String label, required String value}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FFF0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD5ECA6)),
      ),
      child: Row(
        children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(color: const Color(0xFFF3FFE4), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: _green, size: 18),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF888888), fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Bar Chart Painter ─────────────────────────────────────────────────────────

class _BarChartPainter extends CustomPainter {
  final List<int> weekCals;

  _BarChartPainter({required this.weekCals});

  @override
  void paint(Canvas canvas, Size size) {
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const leftMargin = 34.0;
    const bottomMargin = 22.0;
    const topPad = 18.0;

    final chartW = size.width - leftMargin;
    final chartH = size.height - bottomMargin - topPad;

    final maxData = weekCals.isEmpty ? 0 : weekCals.reduce(math.max);
    final maxY = math.max((((maxData / 500).ceil()) * 500).toDouble(), 2000.0);

    final yLevels = <int>[];
    for (int y = 0; y <= maxY.toInt(); y += 500) { yLevels.add(y); }

    final gridPaint = Paint()..color = const Color(0xFFEEEEEE)..strokeWidth = 0.8;
    const labelStyle = TextStyle(color: Color(0xFF888888), fontSize: 9);

    // Grid lines + Y labels
    for (final level in yLevels) {
      final y = topPad + chartH * (1.0 - level / maxY);
      canvas.drawLine(Offset(leftMargin, y), Offset(size.width, y), gridPaint);
      final labelText = level >= 1000
          ? (level % 1000 == 0 ? '${level ~/ 1000}K' : '${(level / 1000).toStringAsFixed(1)}K')
          : '$level';
      final tp = TextPainter(
        text: TextSpan(text: labelText, style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: leftMargin - 4);
      tp.paint(canvas, Offset(leftMargin - tp.width - 4, y - tp.height / 2));
    }

    // Bars + value labels + X labels
    final slotW = chartW / 7;
    final barW = slotW * 0.52;

    for (int i = 0; i < 7; i++) {
      final cal = weekCals[i];
      final cx = leftMargin + slotW * i + slotW / 2;

      if (cal > 0) {
        final barH = (cal / maxY * chartH).clamp(2.0, chartH);
        final barTop = topPad + chartH - barH;
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(cx - barW / 2, barTop, barW, barH),
            topLeft: const Radius.circular(5),
            topRight: const Radius.circular(5),
          ),
          Paint()..color = const Color(0xFF8BC53F),
        );
        // Value label above bar
        final valTp = TextPainter(
          text: TextSpan(
            text: '$cal',
            style: const TextStyle(color: Color(0xFF444444), fontSize: 9, fontWeight: FontWeight.w600),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        valTp.paint(canvas, Offset(cx - valTp.width / 2, barTop - valTp.height - 1));
      }

      // X label
      final dayTp = TextPainter(
        text: TextSpan(text: dayLabels[i], style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      dayTp.paint(canvas, Offset(cx - dayTp.width / 2, topPad + chartH + 6));
    }
  }

  @override
  bool shouldRepaint(_BarChartPainter old) => old.weekCals != weekCals;
}