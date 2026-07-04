import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/widgets/custom_bottom_nav.dart';
import '../../../core/widgets/scan_menu_overlay.dart';
import '../models/meal_plan_model.dart';
import '../services/meal_plan_service.dart';
import 'meal_plan_day_screen.dart';
import '../../recipes/screens/recipes_screen.dart';
import '../../chat/screens/chat_screen.dart' deferred as chat_screen;
import '../../chat/cubits/chat_sessions_cubit.dart' deferred as chat_sessions;
import '../../chat/cubits/conversation_cubit.dart' deferred as chat_conv;

class MealPlanLandingScreen extends StatefulWidget {
  const MealPlanLandingScreen({super.key});

  @override
  State<MealPlanLandingScreen> createState() => _MealPlanLandingScreenState();
}

class _MealPlanLandingScreenState extends State<MealPlanLandingScreen> with ScanMenuMixin {
  final _service = MealPlanService();

  // Midnight-normalized, same as what showDatePicker returns when the user
  // taps a date. Without this, defaulting to DateTime.now() (with a
  // time-of-day component) let _startDate/_endDate end up with mismatched
  // precision after picking just one of them, undercounting _planDays by
  // one day in the UI (the dates actually sent to the backend were still
  // correct, since _fmt() only sends Y-M-D — just the preview badge lied).
  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime _startDate = _today();
  DateTime _endDate = _today().add(const Duration(days: 6));

  bool _generating = false;
  bool _loadingPrev = false;
  String? _dateRangeError;

  static const _green = Color(0xFF72AA12);
  static const _cardGreen = Color(0xFFF3FFE4);
  static const _cardBlue = Color(0xFFF0F5FF);
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  int _navIndex = 2;

  int get _planDays => _endDate.difference(_startDate).inDays + 1;

  String _fmtDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';

  // Checks the range against the user's existing plans so an overlap is
  // caught client-side, with a message naming the conflicting plan, instead
  // of only surfacing the backend's generic overlap error after the request.
  Future<MealPlan?> _findOverlappingPlan(DateTime start, DateTime end) async {
    final result = await _service.getMealPlans(page: 1, limit: 50);
    for (final p in result.plans) {
      if (dateRangesOverlap(start, end, p.startDate, p.endDate)) return p;
    }
    return null;
  }

  Future<void> _generatePlan() async {
    setState(() {
      _generating = true;
      _dateRangeError = null;
    });
    try {
      final overlap = await _findOverlappingPlan(_startDate, _endDate);
      if (overlap != null) {
        setState(() => _dateRangeError =
            'Overlaps with "${overlap.name.isNotEmpty ? overlap.name : 'New Plan'}" '
            '(${_fmtDate(overlap.startDate)} – ${_fmtDate(overlap.endDate)}). Pick a different range.');
        return;
      }
      final plan = await _service.createMealPlan(
        description: 'My meal plan',
        startDate: _startDate,
        endDate: _endDate,
      );
      final suggestions = await _service.getSuggestions(plan.id);
      if (!mounted) return;
      _openDayScreen(plan, suggestions);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _loadPreviousPlan() async {
    setState(() => _loadingPrev = true);
    try {
      // The API's own order isn't creation order (it's start_date), so
      // fetch a real page and sort by createdAt ourselves — same pattern
      // as meal_plan_screen.dart's plan restore and its "previous plans"
      // sheet. limit: 1 would silently return the wrong plan (e.g. one
      // with a later start_date but created earlier).
      final result = await _service.getMealPlans(page: 1, limit: 50);
      if (result.plans.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No previous plans found.')),
        );
        return;
      }
      final sorted = List<MealPlan>.from(result.plans)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final plan = sorted.first;
      final suggestions = await _service.getSuggestions(plan.id);
      if (!mounted) return;
      _openDayScreen(plan, suggestions);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _loadingPrev = false);
    }
  }

  void _openDayScreen(MealPlan plan, MealPlanSuggestions suggestions) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MealPlanDayScreen(plan: plan, suggestions: suggestions),
      ),
    );
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final first = isStart ? DateTime.now() : _startDate.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: _green),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      _dateRangeError = null;
      if (isStart) {
        _startDate = picked;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate.add(const Duration(days: 6));
        }
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _handleNavTap(int index) async {
    if (index == _navIndex) return;
    if (index == 0) {
      Navigator.popUntil(context, (route) => route.isFirst);
      return;
    }
    if (index == 1) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const RecipesScreen()),
      );
      return;
    }
    if (index == 3) {
      await Future.wait([
        chat_screen.loadLibrary(),
        chat_sessions.loadLibrary(),
        chat_conv.loadLibrary(),
      ]);
      if (!mounted) return;
      Navigator.pushReplacement(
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
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F5),
      body: Stack(
        children: [
          SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _header(),
                    const SizedBox(height: 24),
                    _generateCard(),
                    const SizedBox(height: 14),
                    _loadPreviousCard(),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        const Icon(Icons.update_rounded, size: 16, color: Color(0xFF888888)),
                        const SizedBox(width: 6),
                        const Expanded(
                          child: Text(
                            'You can customize everything after the plan is generated.',
                            style: TextStyle(fontSize: 12, color: Color(0xFF888888)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
          Positioned.fill(child: buildScanMenuOverlay()),
        ],
      ),
      bottomNavigationBar: CustomBottomNav(
        currentIndex: _navIndex,
        onTap: _handleNavTap,
        onAddTap: toggleScanMenu,
        isMenuOpen: isScanMenuOpen,
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Meal Planner',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF1B1B1B)),
              ),
              SizedBox(height: 2),
              Text(
                'Let the AI build your perfect plan',
                style: TextStyle(fontSize: 13, color: Color(0xFF888888)),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Icon(Icons.keyboard_arrow_up_rounded, size: 28, color: Color(0xFF888888)),
        ),
      ],
    );
  }

  Widget _generateCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _cardGreen,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD4EDBA), width: 1),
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
                child: const Icon(Icons.auto_awesome, color: _green, size: 20),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Generate New Plan',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1B1B1B)),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Not sure what to eat?\nLet our AI build your perfect plan',
                      style: TextStyle(fontSize: 12, color: Color(0xFF666666)),
                    ),
                  ],
                ),
              ),
              _generating
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2, color: _green),
                    )
                  : GestureDetector(
                      onTap: _generating ? null : _generatePlan,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: _green),
                      ),
                    ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _datePill(label: 'Start', date: _startDate, isStart: true),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(Icons.arrow_forward_rounded, size: 18, color: Color(0xFF888888)),
                ),
                _datePill(label: 'End', date: _endDate, isStart: false),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _cardGreen,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFB5D98C)),
                  ),
                  child: Text(
                    '$_planDays days plan',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _green),
                  ),
                ),
              ],
            ),
          ),
          if (_dateRangeError != null) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.error_outline_rounded, size: 15, color: Colors.red),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _dateRangeError!,
                    style: const TextStyle(fontSize: 12, color: Colors.red, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _datePill({required String label, required DateTime date, required bool isStart}) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final dayName = days[date.weekday - 1];
    final monthName = months[date.month - 1];

    return GestureDetector(
      onTap: () => _pickDate(isStart: isStart),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF888888), fontWeight: FontWeight.w500)),
          const SizedBox(height: 2),
          Text(
            '$dayName, ${date.day} $monthName',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1B1B1B)),
          ),
        ],
      ),
    );
  }

  Widget _loadPreviousCard() {
    return GestureDetector(
      onTap: _loadingPrev ? null : _loadPreviousPlan,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _cardBlue,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFD0DEF5), width: 1),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.history_rounded,
                color: Colors.blue.shade400,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Load Previous Plan',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1B1B1B)),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Reuse your last plan starting today',
                    style: TextStyle(fontSize: 12, color: Color(0xFF666666)),
                  ),
                ],
              ),
            ),
            _loadingPrev
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blue.shade400),
                  )
                : Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.blue.shade400),
          ],
        ),
      ),
    );
  }
}
