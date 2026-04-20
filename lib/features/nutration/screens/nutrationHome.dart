import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/widgets/custom_bottom_nav.dart';
import '../../Log/screens/logFood.dart' as log_screen;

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

  static const int _calGoal = 2900;
  static const double _proteinGoal = 125;
  static const double _fatGoal = 80;
  static const double _carbGoal = 300;

  int get _totalCal => kItems.fold(0, (s, f) => s + f.calories);
  double get _totalProtein => kItems.fold(0.0, (s, f) => s + f.protein);
  double get _totalFat => kItems.fold(0.0, (s, f) => s + f.fat);
  double get _totalCarb => kItems.fold(0.0, (s, f) => s + f.carb);

  List<FoodItem> _itemsFor(MealType m) =>
      kItems.where((f) => f.meal == m).toList();

  void _changeDate(int d) =>
      setState(() => _date = _date.add(Duration(days: d)));

  String get _dateLabel {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final d = _date;
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}  •  ${days[d.weekday - 1]}';
  }

  // FIXED: Navigation function to pass correct info using the correct FoodItem type
  void _navigateToAddFood(String label, String emoji) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => log_screen.FoodLogScreen(
          mealTitle: label,
          mealEmoji: emoji,
          items: [
             // Use log_screen.FoodItem to avoid conflict with local FoodItem
             log_screen.FoodItem(id: '1', name: 'Espresso', kcalPer100: 9, carbsPer100: 1.7, proteinPer100: 0.1, fatPer100: 0.2, unit: '100.0 ml'),
             log_screen.FoodItem(id: '2', name: 'Escarole Soup', kcalPer100: 11, carbsPer100: 2.1, proteinPer100: 1.2, fatPer100: 0.1, unit: '100.0 g'),
             log_screen.FoodItem(id: '3', name: 'Grilled Chicken', kcalPer100: 165, carbsPer100: 0, proteinPer100: 31, fatPer100: 3.6, unit: '100.0 g'),
          ],
          onDone: () => Navigator.pop(context),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
        'FiteBite',
        style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: kText),
      ),
      CircleAvatar(
        radius: 21,
        backgroundColor: const Color(0xFFE8F5E9),
        child: const Icon(Icons.person, color: kGreenDark, size: 22),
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
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: kBorder)),
      child: Icon(icon, size: 20, color: Colors.grey[400]),
    ),
  );

  Widget _calorieCard() {
    final calPct = (_totalCal / _calGoal).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(24), border: Border.all(color: kBorder)),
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
                      Text('${(calPct * 100).round()}%', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: kText)),
                      Text('$_totalCal / $_calGoal kcal', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kTextMuted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: MacroMiniCard(label: 'Protein', value: _totalProtein, goal: _proteinGoal, barColor: kPurple, trackColor: kPurpleLight, labelColor: kPurple)),
              const SizedBox(width: 8),
              Expanded(child: MacroMiniCard(label: 'Fat', value: _totalFat, goal: _fatGoal, barColor: kOrange, trackColor: kOrangeLight, labelColor: kOrange)),
              const SizedBox(width: 8),
              Expanded(child: MacroMiniCard(label: 'Carb', value: _totalCarb, goal: _carbGoal, barColor: kYellow, trackColor: kYellowLight, labelColor: kYellowText)),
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
      decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(24), border: Border.all(color: kBorder)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Text('Daily Log', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kText)),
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
    final totalKcal = items.fold(0, (s, f) => s + f.calories);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => setState(() => _expanded[type] = !isOpen),
          child: Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: const Color(0xFFF8FBF8), borderRadius: BorderRadius.circular(14), border: Border.all(color: kBorder)),
            child: Row(
              children: [
                Container(width: 8, height: 8, decoration: const BoxDecoration(color: kGreen, shape: BoxShape.circle)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kText)),
                      Text('$totalKcal kcal', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kGreenDark)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => _navigateToAddFood(label, emoji),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: kGreen, shape: BoxShape.circle),
                    child: const Icon(Icons.add, color: Colors.white, size: 25),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(isOpen ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, size: 18, color: kTextMuted),
              ],
            ),
          ),
        ),
        if (isOpen) ...[
          const SizedBox(height: 8),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 28),
              child: Center(child: Text('No items added yet', style: TextStyle(color: Colors.grey[400], fontSize: 13))),
            )
          else
            ...items.map((item) => _foodTile(item)),
        ],
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _foodTile(FoodItem item) {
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
                  Text(item.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kText)),
                  Text('${item.calories} kcal', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kTextMuted)),
                ],
              ),
            ),
            GestureDetector(
              onTap: () {},
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), shape: BoxShape.circle),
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
          Text('${value.round()}g', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: kTextMuted)),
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
    if (progress > 0) canvas.drawArc(rect, math.pi, math.pi * progress, false, Paint()..shader = const SweepGradient(startAngle: math.pi, endAngle: 2 * math.pi, colors: [kGreen, kPurple]).createShader(rect)..strokeWidth = 14..style = PaintingStyle.stroke..strokeCap = StrokeCap.round);
  }
  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}

const kGreen = Color(0xFF66BB6A); const kGreenDark = Color(0xFF2E7D32); const kPurple = Color(0xFF7E57C2); const kPurpleLight = Color(0xFFEDE7F6); const kOrange = Color(0xFFFF8C42); const kOrangeLight = Color(0xFFFFF0E6); const kYellow = Color(0xFFFFB300); const kYellowLight = Color(0xFFFFF8E1); const kYellowText = Color(0xFF9A6E00); const kCard = Color(0xFFFFFFFF); const kBg = Color(0xFFF5F7F5); const kBorder = Color(0xFFE8EDE8); const kText = Color(0xFF1A1A1A); const kTextMuted = Color(0xFF888888);

enum MealType { breakfast, lunch, dinner, snacks }
class FoodItem {
  final String name; final MealType meal; final int calories; final double protein, fat, carb;
  const FoodItem({required this.name, required this.meal, required this.calories, required this.protein, required this.fat, required this.carb});
}
const List<FoodItem> kItems = [
  FoodItem(name: 'Ful Medames', meal: MealType.breakfast, calories: 320, protein: 15, fat: 8, carb: 42),
  FoodItem(name: 'Scrambled Eggs', meal: MealType.breakfast, calories: 210, protein: 18, fat: 14, carb: 2),
  FoodItem(name: 'Grilled Chicken', meal: MealType.lunch, calories: 390, protein: 45, fat: 12, carb: 0),
  FoodItem(name: 'Brown Rice', meal: MealType.lunch, calories: 215, protein: 5, fat: 2, carb: 45),
  FoodItem(name: 'Salmon Fillet', meal: MealType.dinner, calories: 420, protein: 46, fat: 22, carb: 0),
  FoodItem(name: 'Almonds', meal: MealType.snacks, calories: 165, protein: 6, fat: 14, carb: 6),
];
