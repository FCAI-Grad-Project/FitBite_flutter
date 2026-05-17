import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/widgets/custom_bottom_nav.dart';
import '../../Log/screens/logFood.dart' as log_screen;
import '../../Log/models/food_item.dart';
import '../models/nutrition_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _date = DateTime.now();
  int _navIndex = 0;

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

  static const int _calGoal = 2900;
  static const double _proteinGoal = 125;
  static const double _fatGoal = 80;
  static const double _carbGoal = 300;

  List<FoodItem> get _allItems => _mealItems.values.expand((l) => l).toList();
  int get _totalCal => _allItems.fold(0, (s, f) => s + f.scaledKcal(f.quantity).toInt());
  double get _totalProtein => _allItems.fold(0.0, (s, f) => s + f.scaledProtein(f.quantity));
  double get _totalFat => _allItems.fold(0.0, (s, f) => s + f.scaledFat(f.quantity));
  double get _totalCarb => _allItems.fold(0.0, (s, f) => s + f.scaledCarbs(f.quantity));

  List<FoodItem> _itemsFor(MealType m) => _mealItems[m]!;

  void _changeDate(int d) =>
      setState(() => _date = _date.add(Duration(days: d)));

  String get _dateLabel {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final d = _date;
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}  •  ${days[d.weekday - 1]}';
  }

  void _navigateToAddFood(MealType type, String label, String emoji) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => log_screen.FoodLogScreen(
          mealTitle: label,
          mealEmoji: emoji,
          items: List.from(_mealItems[type]!),
          onDone: (addedItems) {
            setState(() => _mealItems[type] = addedItems);
          },
        ),
      ),
    );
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
              _calorieCard(),
              const SizedBox(height: 20),
              _dailyLog(),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
      bottomNavigationBar: CustomBottomNav(
        currentIndex: _navIndex,
        onTap: (index) => setState(() => _navIndex = index),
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

  Widget _header() => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      const Text(
        'FitBite',
        style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A)),
      ),
      const CircleAvatar(
        radius: 21,
        backgroundColor: Color(0xFFE8F5E9),
        child: Icon(Icons.person, color: Color(0xFF2E7D32), size: 22),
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
    final calPct = (_totalCal / _calGoal).clamp(0.0, 1.0);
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
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Text('Daily Log', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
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
    final totalKcal = items.fold(0, (s, f) => s + f.scaledKcal(f.quantity).toInt());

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
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14, horizontal: 28),
              child: Center(child: Text('No items added yet', style: TextStyle(color: Colors.grey, fontSize: 13))),
            )
          else
            ...items.map((item) => _foodTile(item, type)),
        ],
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _foodTile(FoodItem item, MealType type) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFECF2EC))),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
                  Text('${item.scaledKcal(item.quantity).toInt()} kcal', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey)),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => setState(() => _mealItems[type]!.remove(item)),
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
}

class MacroMiniCard extends StatelessWidget {
  final String label; final double value, goal; final Color barColor, trackColor, labelColor;
  const MacroMiniCard({super.key, required this.label, required this.value, required this.goal, required this.barColor, required this.trackColor, required this.labelColor});
  @override
  Widget build(BuildContext context) {
    final pct = (value / goal).clamp(0.0, 1.0);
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

