import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/progress_service.dart';
import '../../nutration/screens/body_measurements_screen.dart';
import '../../nutration/screens/edit_goal_screen.dart';
import '../../nutration/screens/date_picker_modal.dart';
import '../../nutration/services/body_service.dart';

// ─── Widget ───────────────────────────────────────────────────────────────────

class ViewProgressPage extends StatefulWidget {
  final double currentWeight;
  final double startWeight;
  final double targetWeight;
  final String goalType;
  final double heightCm;
  final double waistCm;

  const ViewProgressPage({
    super.key,
    required this.currentWeight,
    required this.startWeight,
    required this.targetWeight,
    required this.goalType,
    required this.heightCm,
    required this.waistCm,
  });

  @override
  State<ViewProgressPage> createState() => _ViewProgressPageState();
}

// ─── State ────────────────────────────────────────────────────────────────────

class _ViewProgressPageState extends State<ViewProgressPage> {
  final _analyticsService  = AnalyticsService();
  final _bodyService       = BodyService();
  final _goalStatusService = GoalStatusService();
  final _chartKey          = GlobalKey();

  AnalyticsStats? _stats;
  bool _loading    = true;
  bool _dataLoading = true; // initial parallel fetch

  final List<String> _filters = ['7 Days', '30 Days', '3 Months', '6 Months', '1 Year', 'All'];
  String _selectedFilter = '30 Days';
  int _selectedChartIndex = -1;
  Offset? _lastChartTapPos; // stored by onTapDown before arena resolution

  // Date being viewed/edited (defaults to today)
  late DateTime _selectedDate;

  late double _weightKg;
  late double _heightCm;
  late double _waistCm;
  late double _targetWeight;
  late String _goalType;
  String? _bodyLogId;
  Timer? _weightDebounce;

  @override
  void initState() {
    super.initState();
    _selectedDate = _today();
    _weightKg     = widget.currentWeight;
    _heightCm     = widget.heightCm;
    _waistCm      = widget.waistCm;
    _targetWeight = widget.targetWeight;
    _goalType     = widget.goalType;
    // Run goal status + today's body log in parallel — single setState
    _loadInitialData();
    _loadStats();
  }

  @override
  void dispose() {
    _weightDebounce?.cancel();
    super.dispose();
  }

  DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  bool _isToday(DateTime d) {
    final t = _today();
    return d.year == t.year && d.month == t.month && d.day == t.day;
  }

  String _fmtDate(DateTime d) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  // ── Parallel initial load ─────────────────────────────────────────────────

  Future<void> _loadInitialData() async {
    setState(() => _dataLoading = true);
    final results = await Future.wait([
      _goalStatusService.getGoalStatus(),
      _bodyService.getBodyForDate(_selectedDate),
    ]);
    if (!mounted) return;
    final goal  = results[0] as GoalStatus?;
    final entry = results[1] as BodyLogEntry?;
    setState(() {
      _dataLoading = false;
      if (goal != null) {
        if (goal.currentWeight > 0) _weightKg    = goal.currentWeight;
        if (goal.targetWeight  > 0) _targetWeight = goal.targetWeight;
        _goalType = goal.goalType;
      }
      if (entry != null) {
        _bodyLogId = entry.id.isNotEmpty ? entry.id : null;
        if (entry.weightKg > 0) _weightKg = entry.weightKg;
        if (entry.heightCm > 0) _heightCm = entry.heightCm;
        if (entry.waistCm  > 0) _waistCm  = entry.waistCm;
      }
    });
  }

  Future<void> _loadBodyForDate(DateTime date) async {
    final entry = await _bodyService.getBodyForDate(date);
    if (!mounted) return;
    setState(() {
      _bodyLogId = entry != null && entry.id.isNotEmpty ? entry.id : null;
      if (entry != null) {
        if (entry.weightKg > 0) _weightKg = entry.weightKg;
        if (entry.heightCm > 0) _heightCm = entry.heightCm;
        if (entry.waistCm  > 0) _waistCm  = entry.waistCm;
      } else {
        // No log for this date yet — reset to last known values but clear id
        _bodyLogId = null;
      }
    });
  }

  Future<void> _loadStats() async {
    setState(() => _loading = true);
    final r = _dateRange(_selectedFilter);
    final s = await _analyticsService.getStats(from: r.from, to: r.to);
    if (!mounted) return;
    setState(() {
      _stats              = s;
      _loading            = false;
      _selectedChartIndex = -1;
    });
  }

  void _onFilterChanged(String f) {
    setState(() => _selectedFilter = f);
    _loadStats();
  }

  // ── Calendar date selection ───────────────────────────────────────────────

  void _openCalendar() {
    DatePickerModal.show(
      context,
      selectedDate: _selectedDate,
      onDateSelected: _onDateSelected,
    );
  }

  void _onDateSelected(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    setState(() {
      _selectedDate = normalized;
      _bodyLogId    = null;
      // Reset weight to 0 until we load the new date's data
      _weightKg     = 0;
    });
    _loadBodyForDate(normalized);
  }

  ({DateTime from, DateTime to}) _dateRange(String filter) {
    final today = _today();
    return switch (filter) {
      '7 Days'   => (from: today.subtract(const Duration(days: 6)),  to: today),
      '30 Days'  => (from: today.subtract(const Duration(days: 29)), to: today),
      '3 Months' => (from: DateTime(today.year, today.month - 3, today.day), to: today),
      '6 Months' => (from: DateTime(today.year, today.month - 6, today.day), to: today),
      '1 Year'   => (from: DateTime(today.year - 1, today.month, today.day), to: today),
      _          => (from: DateTime(today.year - 3, today.month, today.day), to: today),
    };
  }

  // ── Weight +/- ─────────────────────────────────────────────────────────────

  void _adjustWeight(double delta) {
    final newWeight = double.parse((_weightKg + delta).toStringAsFixed(1));
    if (newWeight <= 0) return;
    setState(() {
      _weightKg = newWeight;
      _updateChartWeight(newWeight);
    });
    _weightDebounce?.cancel();
    _weightDebounce = Timer(const Duration(milliseconds: 600), () async {
      if (_heightCm <= 0 || _waistCm <= 0) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Complete your measurements in Body Measurements first'),
              backgroundColor: Color(0xFF8BC53F),
            ),
          );
        }
        return;
      }
      final saved = await _bodyService.saveBodyLog(
        _selectedDate, _weightKg, _heightCm, _waistCm,
        existingId: _bodyLogId,
      );
      if (saved != null && mounted) setState(() => _bodyLogId = saved.id);
    });
  }

  // Instantly update the selected date's point on the chart
  void _updateChartWeight(double newWeight) {
    if (_stats == null) return;
    final pts = List<WeightDataPoint>.from(_stats!.weightDataPoints);

    final idx = pts.indexWhere((p) =>
        p.date.year  == _selectedDate.year  &&
        p.date.month == _selectedDate.month &&
        p.date.day   == _selectedDate.day);

    if (idx >= 0) {
      pts[idx] = WeightDataPoint(date: pts[idx].date, weightKg: newWeight);
    } else {
      pts.add(WeightDataPoint(date: _selectedDate, weightKg: newWeight));
      pts.sort((a, b) => a.date.compareTo(b.date));
    }

    final changeKg = pts.length >= 2
        ? pts.last.weightKg - pts.first.weightKg
        : _stats!.weightChangeKg;

    _stats = AnalyticsStats(
      weightDataPoints: pts,
      weightChangeKg:   changeKg,
      dailyTrend:       _stats!.dailyTrend,
      averages:         _stats!.averages,
      targets:          _stats!.targets,
    );
    _selectedChartIndex = -1;
  }

  void _openBodyScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BodyMeasurementsScreen(
          date: _selectedDate,
          initialWeight: _weightKg,
          initialHeight: _heightCm,
          initialWaist:  _waistCm,
          onSaved: (weight, height, waist) {
            setState(() {
              _weightKg = weight;
              _heightCm = height;
              _waistCm  = waist;
              _updateChartWeight(weight);
            });
          },
        ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  double _weightPct() {
    final hasTarget = _targetWeight > 0 && widget.startWeight > 0 && _weightKg > 0;
    if (!hasTarget) return 0;
    final isLose = _goalType.toUpperCase().contains('LOSE');
    final isGain = _goalType.toUpperCase().contains('GAIN') ||
        _goalType.toUpperCase().contains('MUSCLE');
    if (isLose && widget.startWeight > _targetWeight) {
      final total = widget.startWeight - _targetWeight;
      final done  = (widget.startWeight - _weightKg).clamp(0.0, total);
      return (done / total).clamp(0.0, 1.0);
    }
    if (isGain && _targetWeight > widget.startWeight) {
      final total = _targetWeight - widget.startWeight;
      final done  = (_weightKg - widget.startWeight).clamp(0.0, total);
      return (done / total).clamp(0.0, 1.0);
    }
    return (_weightKg - _targetWeight).abs() < 2 ? 1.0 : 0.5;
  }

  String _motivation(int pct) {
    if (pct == 0)  return "Let's get started!";
    if (pct < 25)  return 'Building momentum!';
    if (pct < 50)  return 'Keep going!';
    if (pct < 75)  return "You're on track!";
    if (pct < 100) return 'Almost there!';
    return                'Goal reached! 🎉';
  }

  Map<String, double> _weeklyAverages(List<WeightDataPoint> pts) {
    if (pts.isEmpty) return {'thisWeek': 0, 'lastWeek': 0, 'bestWeek': 0};
    final now             = DateTime.now();
    final startOfThisWeek = now.subtract(Duration(days: now.weekday - 1));
    final startOfLastWeek = startOfThisWeek.subtract(const Duration(days: 7));
    double sumThis = 0, cntThis = 0, sumLast = 0, cntLast = 0;
    final Map<int, List<double>> byWeek = {};
    for (final p in pts) {
      final weekKey = p.date.difference(DateTime(2020)).inDays ~/ 7;
      byWeek.putIfAbsent(weekKey, () => []).add(p.weightKg);
      if (!p.date.isBefore(startOfThisWeek))      { sumThis += p.weightKg; cntThis++; }
      else if (!p.date.isBefore(startOfLastWeek)) { sumLast += p.weightKg; cntLast++; }
    }
    double? bestWeekChange, prevAvg;
    for (final wk in (byWeek.keys.toList()..sort())) {
      final avg = byWeek[wk]!.reduce((a, b) => a + b) / byWeek[wk]!.length;
      if (prevAvg != null) {
        final change = (avg - prevAvg).abs();
        if (bestWeekChange == null || change > bestWeekChange) bestWeekChange = change;
      }
      prevAvg = avg;
    }
    return {
      'thisWeek': cntThis > 0 ? sumThis / cntThis : 0,
      'lastWeek': cntLast > 0 ? sumLast / cntLast : 0,
      'bestWeek': bestWeekChange ?? 0,
    };
  }

  String _estimateWeeks(List<WeightDataPoint> pts) {
    if (pts.isEmpty) return '—';
    // Use the plan start weight (from profile) as the true baseline
    final startWt   = widget.startWeight > 0 ? widget.startWeight : pts.first.weightKg;
    final startDate = pts.first.date;
    final days      = DateTime.now().difference(startDate).inDays;
    if (days == 0) return '—';
    final isLose   = _goalType.toUpperCase().contains('LOSE');
    final trending = isLose ? _weightKg < startWt : _weightKg > startWt;
    if (!trending) return '—';
    final weeklyRate = (startWt - _weightKg).abs() / (days / 7);
    if (weeklyRate < 0.05) return '—';
    final remaining = (_weightKg - _targetWeight).abs();
    if (remaining < 0.2) return 'Goal reached!';
    return '${(remaining / (weeklyRate * 1.2)).ceil()} – ${(remaining / (weeklyRate * 0.8)).ceil()} weeks';
  }

  List<_Milestone> _milestones() {
    if (widget.startWeight <= 0 || _targetWeight <= 0) return [];
    const n      = 5;
    final isLose = widget.startWeight > _targetWeight;
    final result = <_Milestone>[];
    bool foundNext = false;
    for (int i = 0; i < n; i++) {
      final w = double.parse(
          (widget.startWeight + (_targetWeight - widget.startWeight) * i / (n - 1))
              .toStringAsFixed(1));
      _MilestoneState state;
      if (i == 0) {
        state = _MilestoneState.start;
      } else {
        final reached = isLose ? _weightKg <= w : _weightKg >= w;
        if (reached) {
          state = _MilestoneState.reached;
        } else if (!foundNext) {
          state = _MilestoneState.next; foundNext = true;
        } else {
          state = _MilestoneState.locked;
        }
      }
      result.add(_Milestone(weight: w, state: state));
    }
    return result;
  }

  // ── BUILD ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final pct    = _weightPct();
    final pctInt = (pct * 100).round();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _appBar(),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  if (_selectedChartIndex >= 0) setState(() => _selectedChartIndex = -1);
                },
                child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _goalCard(pct, pctInt),
                    const SizedBox(height: 16),
                    _filterRow(),
                    const SizedBox(height: 16),
                    _weightTrendCard(),
                    const SizedBox(height: 16),
                    _summaryRow(pctInt),
                    const SizedBox(height: 16),
                    _milestonesCard(),
                    const SizedBox(height: 16),
                    _motivationBanner(pctInt),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────
  //  APP BAR
  // ─────────────────────────────────────────
  Widget _appBar() {
    final dateLabel = _isToday(_selectedDate) ? 'Today' : _fmtDate(_selectedDate);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Back button
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: _iconBox(Icons.arrow_back_ios_new_rounded),
          ),
          // Title + selected date
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('View Progress',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
                const SizedBox(height: 2),
                Text(dateLabel,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF8BC53F))),
              ],
            ),
          ),
          // Calendar picker (same style as home page)
          GestureDetector(
            onTap: _openCalendar,
            child: _iconBox(Icons.calendar_today_outlined),
          ),
        ],
      ),
    );
  }

  Widget _iconBox(IconData icon) => Container(
    width: 36, height: 36,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 6, offset: const Offset(0, 2))],
    ),
    child: Icon(icon, size: 16, color: const Color(0xFF1A1A2E)),
  );

  // ─────────────────────────────────────────
  //  GOAL PROGRESS CARD
  // ─────────────────────────────────────────
  Widget _goalCard(double pct, int pctInt) {
    final kgRemaining = (_weightKg - _targetWeight).abs();
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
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
                onTap: _openBodyScreen,
                child: const Row(children: [
                  Icon(Icons.monitor_weight_outlined, size: 14, color: Color(0xFF8BC53F)),
                  SizedBox(width: 4),
                  Text('Body Measurements',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF8BC53F))),
                  SizedBox(width: 2),
                  Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF8BC53F)),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 90,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RichText(
                      text: TextSpan(children: [
                        TextSpan(text: '$pctInt',
                            style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A), height: 1.0)),
                        const TextSpan(text: '%',
                            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Color(0xFF8BC53F))),
                      ]),
                    ),
                    const SizedBox(height: 4),
                    Text(_motivation(pctInt),
                        style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomPaint(
                    painter: _ProgressCurvePainter(progress: pct),
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(color: const Color(0xFFF3FFE4), borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                // Show which date weight is for if not today
                if (!_isToday(_selectedDate))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('Weight on ${_fmtDate(_selectedDate)}',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF8BC53F), fontWeight: FontWeight.w600)),
                  ),
                const Text('Current Weight',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF8BC53F))),
                const SizedBox(height: 12),
                _dataLoading
                    ? const SizedBox(height: 40, child: Center(child: CircularProgressIndicator(color: Color(0xFF8BC53F), strokeWidth: 2)))
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _circleBtn(Icons.remove, () => _adjustWeight(-0.1)),
                          const SizedBox(width: 16),
                          Column(children: [
                            Text(
                              _weightKg > 0 ? _weightKg.toStringAsFixed(1) : '—',
                              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A), height: 1.0),
                            ),
                            if (_weightKg > 0)
                              const Text('kg', style: TextStyle(fontSize: 12, color: Color(0xFF8BC53F), fontWeight: FontWeight.w600)),
                          ]),
                          const SizedBox(width: 16),
                          _circleBtn(Icons.add, () => _adjustWeight(0.1)),
                        ],
                      ),
                if (_targetWeight > 0) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.shopping_bag_outlined, size: 13, color: Color(0xFF8BC53F)),
                      const SizedBox(width: 4),
                      Text('Goal: ${_targetWeight.toStringAsFixed(1)} kg',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF8BC53F), fontWeight: FontWeight.w600)),
                      if (kgRemaining > 0.1) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                          child: Text('${kgRemaining.toStringAsFixed(1)} kg to go',
                              style: const TextStyle(fontSize: 11, color: Color(0xFF8BC53F), fontWeight: FontWeight.w700)),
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

  Widget _circleBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 36, height: 36,
      decoration: BoxDecoration(
          color: Colors.white, shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF8BC53F))),
      child: Icon(icon, size: 18, color: const Color(0xFF8BC53F)),
    ),
  );

  // ─────────────────────────────────────────
  //  FILTER ROW
  // ─────────────────────────────────────────
  Widget _filterRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _filters.map((f) {
          final sel = f == _selectedFilter;
          return GestureDetector(
            onTap: () => _onFilterChanged(f),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: sel ? const Color(0xFF8BC53F) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: sel ? const Color(0xFF8BC53F) : const Color(0xFFE5E7EB)),
              ),
              child: Text(f,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                      color: sel ? Colors.white : const Color(0xFF6B7280))),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─────────────────────────────────────────
  //  WEIGHT TREND CARD
  // ─────────────────────────────────────────
  Widget _weightTrendCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Weight Trend',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
              if (!_loading && _stats != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${_stats!.weightChangeKg >= 0 ? '+' : ''}${_stats!.weightChangeKg.toStringAsFixed(1)} kg',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
                          color: _stats!.weightChangeKg <= 0 ? const Color(0xFF8BC53F) : const Color(0xFFEF4444)),
                    ),
                    Text('vs $_selectedFilter',
                        style: const TextStyle(fontSize: 10, color: Color(0xFF9CA3AF))),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (_loading)
            const SizedBox(height: 180, child: Center(child: CircularProgressIndicator(color: Color(0xFF8BC53F))))
          else if (_stats == null || _stats!.weightDataPoints.length < 2)
            const SizedBox(height: 100, child: Center(
              child: Text('No weight data for this period',
                  style: TextStyle(fontSize: 13, color: Color(0xFF9CA3AF))),
            ))
          else
            GestureDetector(
              onTapDown: (d) {
                // Store position early (non-competitive — fires before arena resolves)
                final renderBox = _chartKey.currentContext?.findRenderObject() as RenderBox?;
                if (renderBox != null) {
                  _lastChartTapPos = renderBox.globalToLocal(d.globalPosition);
                }
              },
              onTap: () {
                // Competitive — inner wins so the outer dismiss detector won't fire
                final pts = _stats?.weightDataPoints ?? [];
                final pos = _lastChartTapPos;
                if (pts.length < 2 || pos == null) {
                  setState(() => _selectedChartIndex = -1);
                  return;
                }
                final renderBox = _chartKey.currentContext?.findRenderObject() as RenderBox?;
                if (renderBox == null) return;
                final chartW = renderBox.size.width - _WeightLinePainter.lPad - _WeightLinePainter.rPad;
                final chartX = (pos.dx - _WeightLinePainter.lPad).clamp(0.0, chartW);
                final frac   = chartX / chartW;
                setState(() => _selectedChartIndex = (frac * (pts.length - 1)).round());
              },
              child: SizedBox(
                key: _chartKey,
                height: 200,
                child: CustomPaint(
                  painter: _WeightLinePainter(
                    points:        _stats!.weightDataPoints,
                    selectedIndex: _selectedChartIndex,
                    startWeight:   widget.startWeight,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  //  SUMMARY + WEEKLY AVERAGE
  // ─────────────────────────────────────────
  Widget _summaryRow(int pctInt) {
    final pts    = _stats?.weightDataPoints ?? [];
    final wa     = _weeklyAverages(pts);
    final total  = _weightKg - widget.startWeight;
    final isLose = _goalType.toUpperCase().contains('LOSE');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _summaryCard('Progress Summary', [
          _statRow(Icons.flag_outlined,             'Starting Weight', '${widget.startWeight.toStringAsFixed(1)} kg'),
          _statRow(Icons.accessibility_new_rounded, 'Current Weight',  '${_weightKg.toStringAsFixed(1)} kg'),
          _statRow(Icons.trending_down_rounded,     'Total Change',
              '${total >= 0 ? '+' : ''}${total.toStringAsFixed(1)} kg',
              valueColor: (total < 0 && isLose) || (total > 0 && !isLose)
                  ? const Color(0xFF8BC53F) : const Color(0xFFEF4444)),
          _statRow(Icons.percent_rounded,           'Goal Progress',   '$pctInt%'),
          _statRow(Icons.sports_score_outlined,     'Goal Weight',     '${_targetWeight.toStringAsFixed(1)} kg'),
        ])),
        const SizedBox(width: 12),
        Expanded(child: _summaryCard('Weekly Average', [
          _statRow(Icons.calendar_today_outlined, 'This Week',
              (wa['thisWeek'] ?? 0) > 0 ? '${wa['thisWeek']!.toStringAsFixed(1)} kg' : '—'),
          _statRow(Icons.history_rounded,         'Last Week',
              (wa['lastWeek'] ?? 0) > 0 ? '${wa['lastWeek']!.toStringAsFixed(1)} kg' : '—'),
          _statRow(Icons.star_outline_rounded,    'Best Week',
              (wa['bestWeek'] ?? 0) > 0.01 ? '${wa['bestWeek']!.toStringAsFixed(1)} kg' : '—'),
          _statRow(Icons.my_location_rounded,     'To Goal',
              '${(_weightKg - _targetWeight).abs().toStringAsFixed(1)} kg'),
          _statRow(Icons.timer_outlined,          'Est. Reach Goal', _estimateWeeks(pts)),
        ])),
      ],
    );
  }

  Widget _summaryCard(String title, List<Widget> rows) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _card(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
        const SizedBox(height: 10),
        ...rows,
      ],
    ),
  );

  Widget _statRow(IconData icon, String label, String value, {Color? valueColor}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(children: [
      Icon(icon, size: 15, color: const Color(0xFF8BC53F)),
      const SizedBox(width: 6),
      Expanded(child: Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF888888)))),
      Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
          color: valueColor ?? const Color(0xFF1A1A1A))),
    ]),
  );

  // ─────────────────────────────────────────
  //  MILESTONES
  // ─────────────────────────────────────────
  Widget _milestonesCard() {
    final milestones = _milestones();
    if (milestones.isEmpty) return const SizedBox();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Milestones',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
              GestureDetector(
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => EditGoalScreen(onSaved: (_) {
                      _loadInitialData();
                      _loadStats();
                    }))),
                child: const Text('Edit Goals',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF8BC53F))),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: List.generate(milestones.length * 2 - 1, (i) {
              if (i.isOdd) {
                final leftDone = milestones[i ~/ 2].state == _MilestoneState.start ||
                    milestones[i ~/ 2].state == _MilestoneState.reached;
                return Expanded(child: Container(height: 3,
                    color: leftDone ? const Color(0xFF8BC53F) : const Color(0xFFE0E0E0)));
              }
              return _milestoneNode(milestones[i ~/ 2]);
            }),
          ),
          const SizedBox(height: 8),
          Row(
            children: milestones.map((m) => Expanded(
              child: Column(children: [
                Text('${m.weight.toStringAsFixed(m.weight % 1 == 0 ? 0 : 1)} kg',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
                Text(_milestoneLabel(m.state), textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 10, color: _milestoneSubColor(m.state))),
              ]),
            )).toList(),
          ),
        ],
      ),
    );
  }

  Widget _milestoneNode(_Milestone m) {
    switch (m.state) {
      case _MilestoneState.start:
      case _MilestoneState.reached:
        return Container(width: 36, height: 36,
            decoration: const BoxDecoration(color: Color(0xFF8BC53F), shape: BoxShape.circle),
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 18));
      case _MilestoneState.next:
        return Container(width: 36, height: 36,
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF8BC53F), width: 2.5)),
            child: const Icon(Icons.star_rounded, color: Color(0xFF8BC53F), size: 18));
      case _MilestoneState.locked:
      case _MilestoneState.goal:
        return Container(width: 36, height: 36,
            decoration: BoxDecoration(color: Colors.grey.shade200, shape: BoxShape.circle),
            child: const Icon(Icons.lock_outline_rounded, color: Colors.grey, size: 16));
    }
  }

  String _milestoneLabel(_MilestoneState s) => switch (s) {
    _MilestoneState.start   => 'Start',
    _MilestoneState.reached => 'Reached',
    _MilestoneState.next    => 'Next',
    _MilestoneState.locked  => 'Locked',
    _MilestoneState.goal    => 'Goal',
  };

  Color _milestoneSubColor(_MilestoneState s) =>
      (s == _MilestoneState.start || s == _MilestoneState.reached || s == _MilestoneState.next)
          ? const Color(0xFF8BC53F)
          : Colors.grey;

  // ─────────────────────────────────────────
  //  MOTIVATION BANNER
  // ─────────────────────────────────────────
  Widget _motivationBanner(int pctInt) {
    final (title, sub) = pctInt >= 100
        ? ('You crushed it! Goal achieved.', 'Set a new goal to keep the momentum!')
        : pctInt >= 75
            ? ('Almost there! Keep pushing.', "You're so close — don't stop now!")
            : pctInt >= 50
                ? ('Halfway through — great work!', 'Stay consistent, results are coming.')
                : pctInt >= 25
                    ? ("Great job! You're doing amazing.", 'Keep going, consistency is the key!')
                    : ('Every step counts!', 'Small wins add up to big results.');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFFF3FFE4), borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: const Color(0xFF8BC53F).withValues(alpha: 0.15), shape: BoxShape.circle),
          child: const Icon(Icons.emoji_events_rounded, color: Color(0xFF8BC53F), size: 26),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(fontSize: 12, color: Color(0xFF666666))),
        ])),
        const Text('🎉', style: TextStyle(fontSize: 28)),
      ]),
    );
  }

  BoxDecoration _card() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
  );
}

// ─── Models ───────────────────────────────────────────────────────────────────

enum _MilestoneState { start, reached, next, locked, goal }

class _Milestone {
  final double weight;
  final _MilestoneState state;
  const _Milestone({required this.weight, required this.state});
}

// ─── Painters ─────────────────────────────────────────────────────────────────

class _ProgressCurvePainter extends CustomPainter {
  final double progress;
  const _ProgressCurvePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final p      = progress.clamp(0.0, 1.0);
    final w      = size.width;
    final h      = size.height;
    final startY = h * 0.90;
    final endY   = (h * (0.90 - p * 0.82)).clamp(h * 0.08, h * 0.90);
    const dotR   = 9.0;
    final endX   = w - dotR;

    final path = Path()
      ..moveTo(0, startY)
      ..cubicTo(w * 0.35, startY, w * 0.65, endY + (startY - endY) * 0.10, endX, endY);

    canvas.drawPath(
      Path.from(path)..lineTo(endX, h)..lineTo(0, h)..close(),
      Paint()
        ..style = PaintingStyle.fill
        ..shader = LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [const Color(0xFF8BC53F).withValues(alpha: 0.50),
                   const Color(0xFF8BC53F).withValues(alpha: 0.06)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    canvas.drawPath(path,
        Paint()..style = PaintingStyle.stroke..color = const Color(0xFF8BC53F)
               ..strokeWidth = 3.0..strokeCap = StrokeCap.round);

    canvas.drawCircle(Offset(endX, endY), dotR, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(endX, endY), dotR,
        Paint()..style = PaintingStyle.stroke..color = const Color(0xFF8BC53F)..strokeWidth = 2.5);
  }

  @override
  bool shouldRepaint(_ProgressCurvePainter old) => old.progress != progress;
}

// ─────────────────────────────────────────
//  WEIGHT LINE CHART
// ─────────────────────────────────────────
class _WeightLinePainter extends CustomPainter {
  final List<WeightDataPoint> points;
  final int selectedIndex;
  final double? startWeight;

  const _WeightLinePainter({
    required this.points,
    required this.selectedIndex,
    this.startWeight,
  });

  static const lPad   = 38.0;
  static const rPad   = 12.0;
  static const _tPad  = 16.0;
  static const _bPad  = 28.0;
  static const _months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final chartW  = size.width  - lPad - rPad;
    final chartH  = size.height - _tPad - _bPad;
    final weights = points.map((p) => p.weightKg).toList();

    final hasStart = startWeight != null && startWeight! > 0;
    final minW  = math.min(weights.reduce(math.min), hasStart ? startWeight! : double.infinity);
    final maxW  = math.max(weights.reduce(math.max), hasStart ? startWeight! : double.negativeInfinity);
    final range = (maxW - minW).clamp(1.0, double.infinity);
    final minY  = minW - range * 0.20;
    final maxY  = maxW + range * 0.20;
    double yFor(double weight) => _tPad + chartH - ((weight - minY) / (maxY - minY)) * chartH;

    Offset pt(int i) => Offset(
      lPad  + (i / (points.length - 1)) * chartW,
      _tPad + chartH - ((points[i].weightKg - minY) / (maxY - minY)) * chartH,
    );

    final labelStyle = TextStyle(fontSize: 9, color: Colors.grey.shade500);

    // Y-axis grid + labels
    const gridCount = 4;
    for (int i = 0; i <= gridCount; i++) {
      final y = _tPad + (chartH / gridCount) * i;
      final w = maxY - (maxY - minY) * (i / gridCount);
      canvas.drawLine(Offset(lPad, y), Offset(lPad + chartW, y),
          Paint()..color = const Color(0xFFF0F0F0)..strokeWidth = 1);
      // 1 decimal place, not 0 — with a tight range (e.g. stretched to fit
      // the goal-start line below) adjacent gridlines can be under 1kg
      // apart, and rounding to a whole number made two of them display the
      // identical label.
      _drawText(canvas, w.toStringAsFixed(1), Offset(0, y - 5), labelStyle, maxW: lPad - 4);
    }

    // X-axis labels
    final labelCount = math.min(6, points.length);
    final step       = (points.length - 1) / math.max(1, labelCount - 1);
    for (int i = 0; i < labelCount; i++) {
      final idx = (i * step).round().clamp(0, points.length - 1);
      final x   = lPad + (idx / (points.length - 1)) * chartW;
      final d   = points[idx].date;
      _drawText(canvas, '${d.day} ${_months[d.month - 1]}',
          Offset(x - 18, _tPad + chartH + 6), labelStyle, maxW: 36);
    }

    // Line path
    final linePath = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (int i = 1; i < points.length; i++) { linePath.lineTo(pt(i).dx, pt(i).dy); }

    // Fill below
    canvas.drawPath(
      Path.from(linePath)
        ..lineTo(pt(points.length - 1).dx, _tPad + chartH)
        ..lineTo(lPad, _tPad + chartH)
        ..close(),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [const Color(0xFF8BC53F).withValues(alpha: 0.42),
                   const Color(0xFF8BC53F).withValues(alpha: 0.04)],
        ).createShader(Rect.fromLTWH(lPad, _tPad, chartW, chartH)),
    );

    // Line
    canvas.drawPath(linePath,
        Paint()..color = const Color(0xFF8BC53F)..strokeWidth = 2.5
               ..style = PaintingStyle.stroke..strokeCap = StrokeCap.round
               ..strokeJoin = StrokeJoin.round);

    // Goal-start reference line — the weight the current goal is measured
    // from (goals.startWeight, reset server-side whenever the goal itself
    // changes). Deliberately NOT drawn as a dot/point: there's no "date the
    // goal started" on the backend, so a marker on the timeline would claim
    // a specific date that isn't real. A plain threshold line makes no such
    // claim — it just says "this is the value," not "this happened here."
    if (hasStart) {
      final startY = yFor(startWeight!);
      final dashPaint = Paint()
        ..color = const Color(0xFF9C27B0)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      const dashW = 5.0, gapW = 4.0;
      double dashX = lPad;
      while (dashX < lPad + chartW) {
        canvas.drawLine(Offset(dashX, startY), Offset(math.min(dashX + dashW, lPad + chartW), startY), dashPaint);
        dashX += dashW + gapW;
      }
      _drawText(canvas, 'Goal start ${startWeight!.toStringAsFixed(1)} kg',
          Offset(lPad + 4, startY - 14),
          const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(0xFF9C27B0)),
          maxW: chartW - 8);
    }

    // Dots
    for (int i = 0; i < points.length; i++) {
      if (i == selectedIndex) continue;
      final p = pt(i);
      canvas.drawCircle(p, 3.5, Paint()..color = Colors.white);
      canvas.drawCircle(p, 3.5, Paint()..color = const Color(0xFF8BC53F)
          ..style = PaintingStyle.stroke..strokeWidth = 1.5);
    }

    if (selectedIndex < 0 || selectedIndex >= points.length) return;

    // Active dot
    final ap = pt(selectedIndex);
    canvas.drawCircle(ap, 7, Paint()..color = const Color(0xFF8BC53F));
    canvas.drawCircle(ap, 4, Paint()..color = Colors.white);

    // Tooltip
    final d         = points[selectedIndex].date;
    final weightStr = '${points[selectedIndex].weightKg.toStringAsFixed(1)} kg';
    final dateStr   = '${d.day} ${_months[d.month - 1]} ${d.year}';
    const wStyle    = TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white);
    const dStyle    = TextStyle(fontSize: 10, color: Color(0xFFCCCCCC));
    final wTp = TextPainter(text: TextSpan(text: weightStr, style: wStyle), textDirection: TextDirection.ltr)..layout();
    final dTp = TextPainter(text: TextSpan(text: dateStr,   style: dStyle), textDirection: TextDirection.ltr)..layout();
    const pad = 8.0;
    final bw  = math.max(wTp.width, dTp.width) + pad * 2;
    final bh  = wTp.height + dTp.height + pad * 2 + 4;
    double bx = (ap.dx - bw / 2).clamp(lPad, size.width - bw - rPad);
    double by = ap.dy - bh - 12;
    if (by < 0) by = ap.dy + 12;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bx, by, bw, bh), const Radius.circular(8)),
        Paint()..color = const Color(0xFF1A1A2E));
    wTp.paint(canvas, Offset(bx + pad, by + pad));
    dTp.paint(canvas, Offset(bx + pad, by + pad + wTp.height + 4));
  }

  void _drawText(Canvas canvas, String text, Offset offset, TextStyle style, {double maxW = 200}) {
    (TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr)
      ..layout(maxWidth: maxW))
        .paint(canvas, offset);
  }

  @override
  bool shouldRepaint(_WeightLinePainter old) =>
      old.points != points || old.selectedIndex != selectedIndex || old.startWeight != startWeight;
}
