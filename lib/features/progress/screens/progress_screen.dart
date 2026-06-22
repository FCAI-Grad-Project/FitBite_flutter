import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/progress_service.dart';

import '../../nutration/screens/body_measurements_screen.dart';
import '../../setup/service/profile_service.dart';
import '../../nutration/services/body_service.dart';
import 'dart:ui';
// ─────────────────────────────────────────
//  MAIN PAGE
// ─────────────────────────────────────────
class ViewProgressPage extends StatefulWidget {
  const ViewProgressPage({super.key});

  @override
  State<ViewProgressPage> createState() => _ViewProgressPageState();
}

class _ViewProgressPageState extends State<ViewProgressPage> {
  // ── Services ──────────────────────────────────────────────────────────────
  final _goalsService     = GoalStatusService();
  final _analyticsService = AnalyticsService();
  final _bodyService      = BodyService();

  // ── Goal status (from API) ────────────────────────────────────────────────
  GoalStatus? _goalStatus;
  bool _goalLoading = true;

  // ── Analytics ─────────────────────────────────────────────────────────────
  AnalyticsStats? _analyticsStats;
  bool _analyticsLoading = true;

  // ── Filters & macros ──────────────────────────────────────────────────────
  final List<String> _filters = ['1W', '1M', '3M', '6M'];
  String _selectedFilter = '1W';

  final List<String> _macros = ['Calories', 'Protein', 'Carbs', 'Fat'];
  String _selectedMacro = 'Calories';

  // ── Body fallback (used in _adjustWeight if API not loaded yet) ───────────
  double _heightCm = 0;
  double _waistCm  = 0;

  // ─────────────────────────────────────────
  //  LIFECYCLE
  // ─────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _loadGoalStatus();
    _loadAnalytics();
  }

  Future<void> _loadGoalStatus() async {
    setState(() => _goalLoading = true);
    final status = await _goalsService.getGoalStatus();
    if (!mounted) return;
    setState(() {
      _goalStatus  = status;
      _goalLoading = false;
    });
  }

  Future<void> _loadAnalytics() async {
    setState(() => _analyticsLoading = true);
    final range = AnalyticsService.dateRangeFor(_selectedFilter);
    final stats = await _analyticsService.getStats(from: range.from, to: range.to);
    if (!mounted) return;
    setState(() {
      _analyticsStats   = stats;
      _analyticsLoading = false;
    });
  }

  void _onFilterChanged(String filter) {
    setState(() => _selectedFilter = filter);
    _loadAnalytics();
  }

  // ─────────────────────────────────────────
  //  ADJUST WEIGHT  (+/- buttons)
  // ─────────────────────────────────────────
  Future<void> _adjustWeight(double delta) async {
    final current = _goalStatus?.currentWeight ?? 0;
    if (current == 0) return;
    final newWeight = (current + delta).clamp(20.0, 300.0);

    // Optimistic local update
    setState(() {
      _goalStatus = GoalStatus(
        goalType:                _goalStatus!.goalType,
        currentWeight:           newWeight,
        targetWeight:            _goalStatus!.targetWeight,
        goalProgressPct:         _goalStatus!.goalProgressPct,
        statusLabel:             _goalStatus!.statusLabel,
        tdeeEstimate:            _goalStatus!.tdeeEstimate,
        dailyCalorieTarget:      _goalStatus!.dailyCalorieTarget,
        adaptationConfidence:    _goalStatus!.adaptationConfidence,
        plateauDetected:         _goalStatus!.plateauDetected,
        streakDays:              _goalStatus!.streakDays,
        daysUntilNextAdaptation: _goalStatus!.daysUntilNextAdaptation,
      );
    });

    // Save to backend via BodyService (same service BodyMeasurementsScreen uses)
    try {
      final today    = DateTime.now();
      final existing = await _bodyService.getBodyForDate(today);
      final h = existing?.heightCm ?? _heightCm;
      final w = existing?.waistCm  ?? _waistCm;
      await _bodyService.saveBodyLog(
        today, newWeight, h, w,
        existingId: (existing?.id.isNotEmpty == true) ? existing!.id : null,
      );
      // Refresh goal status after save
      await _loadGoalStatus();
    } catch (e) {
      debugPrint('_adjustWeight: $e');
    }
  }

  // ─────────────────────────────────────────
  //  OPEN BODY SCREEN
  // ─────────────────────────────────────────
  void _openBodyScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BodyMeasurementsScreen(
          date: DateTime.now(),
          initialWeight: _goalStatus?.currentWeight ?? 0,
          initialHeight: _heightCm,
          initialWaist:  _waistCm,
          onSaved: (weight, height, waist) {
            setState(() {
              _heightCm = height;
              _waistCm  = waist;
            });
            _loadGoalStatus();
          },
        ),
      ),
    );
  }

  // ─────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildGoalProgressCard(),
                    const SizedBox(height: 16),
                    _buildFilterRow(),
                    const SizedBox(height: 16),
                    _buildWeightTrendCard(),
                    const SizedBox(height: 24),
                    _buildDailyMacrosSection(),
                    const SizedBox(height: 16),
                    _buildWeeklyOverviewCard(),
                    const SizedBox(height: 24),
                  ],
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
  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 6, offset: const Offset(0, 2))],
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: Color(0xFF1A1A2E)),
            ),
          ),
          const Expanded(
            child: Text(
              'View Progress',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E)),
            ),
          ),
          const SizedBox(width: 36), // balance
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  //  GOAL PROGRESS CARD
  // ─────────────────────────────────────────
  Widget _buildGoalProgressCard() {
    if (_goalLoading) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: const CircularProgressIndicator(color: Color(0xFF8BC53F)),
      );
    }

    final status = _goalStatus;

    // ── progress calculation ───────────────────────────────────────────────
    double weightPct   = 0;
    double kgRemaining = 0;

    if (status != null) {
      // Use API value directly if available
      if (status.goalProgressPct > 0) {
        weightPct = (status.goalProgressPct / 100).clamp(0.0, 1.0);
      } else if (status.targetWeight > 0 && status.currentWeight > 0) {
        final isLose = status.goalType.toUpperCase().contains('LOSE');
        final isGain = status.goalType.toUpperCase().contains('GAIN') ||
            status.goalType.toUpperCase().contains('MUSCLE');
        // need start weight — fallback to analytics start
        final startW = _analyticsStats?.weightDataPoints.isNotEmpty == true
            ? _analyticsStats!.weightDataPoints.first.weightKg
            : status.currentWeight;

        if (isLose && startW > status.targetWeight) {
          final total = startW - status.targetWeight;
          final done  = (startW - status.currentWeight).clamp(0.0, total);
          weightPct   = (done / total).clamp(0.0, 1.0);
        } else if (isGain && status.targetWeight > startW) {
          final total = status.targetWeight - startW;
          final done  = (status.currentWeight - startW).clamp(0.0, total);
          weightPct   = (done / total).clamp(0.0, 1.0);
        } else {
          weightPct = (status.currentWeight - status.targetWeight).abs() < 2 ? 1.0 : 0.5;
        }
      }

      if (status.targetWeight > 0 && status.currentWeight > 0) {
        final isLose = status.goalType.toUpperCase().contains('LOSE');
        kgRemaining = isLose
            ? (status.currentWeight - status.targetWeight).clamp(0.0, double.infinity)
            : (status.targetWeight - status.currentWeight).clamp(0.0, double.infinity);
      }
    }

    final pctInt = (weightPct * 100).round();
    final String motivation;
    if (status == null || pctInt == 0) {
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

    final weightKg      = status?.currentWeight ?? 0;
    final targetWeightKg = status?.targetWeight ?? 0;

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
          // ── Header ────────────────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(children: [
                Icon(Icons.track_changes_rounded, color: Color(0xFF8BC53F), size: 22),
                SizedBox(width: 8),
                Text('Goal Progress',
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

          // ── % + curve ─────────────────────────────────────────────────────
          SizedBox(
            height: 90,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(children: [
                        TextSpan(
                          text: '$pctInt',
                          style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A), height: 1.0),
                        ),
                        const TextSpan(
                          text: '%',
                          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Color(0xFF8BC53F)),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 4),
                    Text(motivation,
                        style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
                  ],
                ),
                const SizedBox(width: 12),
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

          // ── Current weight ────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(color: const Color(0xFFF3FFE4), borderRadius: BorderRadius.circular(16)),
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
                        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF8BC53F))),
                        child: const Icon(Icons.remove, size: 18, color: Color(0xFF8BC53F)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      children: [
                        Text(
                          weightKg > 0 ? weightKg.toStringAsFixed(1) : '—',
                          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A), height: 1.0),
                        ),
                        if (weightKg > 0)
                          const Text('kg', style: TextStyle(fontSize: 12, color: Color(0xFF8BC53F), fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: () => _adjustWeight(0.1),
                      child: Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF8BC53F))),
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
                      if (kgRemaining > 0) ...[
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

  // ─────────────────────────────────────────
  //  FILTER ROW
  // ─────────────────────────────────────────
  Widget _buildFilterRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _filters.map((f) {
          final selected = f == _selectedFilter;
          return GestureDetector(
            onTap: () => _onFilterChanged(f),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? const Color(0xFF8BC53F) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: selected ? const Color(0xFF8BC53F) : const Color(0xFFE5E7EB)),
                boxShadow: selected
                    ? [BoxShadow(color: const Color(0xFF8BC53F).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))]
                    : [],
              ),
              child: Text(f,
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : const Color(0xFF6B7280))),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─────────────────────────────────────────
  //  WEIGHT TREND CARD
  // ─────────────────────────────────────────
  Widget _buildWeightTrendCard() {
    if (_analyticsLoading) {
      return Container(
        height: 200, alignment: Alignment.center,
        decoration: _cardDecoration(),
        child: const CircularProgressIndicator(color: Color(0xFF8BC53F)),
      );
    }

    final stats = _analyticsStats;
    if (stats == null || stats.weightDataPoints.isEmpty) {
      return Container(
        height: 100, alignment: Alignment.center,
        decoration: _cardDecoration(),
        child: Text('No weight data for this period',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
      );
    }

    final aggregated = AnalyticsService.aggregateWeight(stats.weightDataPoints, _selectedFilter);
    if (aggregated.isEmpty) return const SizedBox();

    final spots = aggregated.asMap().entries
        .map((e) => FlSpot(e.key.toDouble(), e.value.value))
        .toList();

    final minY = (aggregated.map((e) => e.value).reduce((a, b) => a < b ? a : b) - 1).floorToDouble();
    final maxY = (aggregated.map((e) => e.value).reduce((a, b) => a > b ? a : b) + 1).ceilToDouble();
    final labels  = aggregated.map((e) => e.label).toList();
    final change  = stats.weightChangeKg;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Weight Trend',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${change >= 0 ? '+' : ''}${change.toStringAsFixed(1)} kg',
                    style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700,
                      color: change <= 0 ? const Color(0xFF8BC53F) : const Color(0xFFEF4444),
                    ),
                  ),
                  Text('vs $_selectedFilter',
                      style: const TextStyle(fontSize: 10, color: Color(0xFF9CA3AF))),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 160,
            child: LineChart(LineChartData(
              minY: minY, maxY: maxY,
              gridData: FlGridData(
                show: true, drawVerticalLine: false, horizontalInterval: 2,
                getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFFF3F4F6), strokeWidth: 1),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(sideTitles: SideTitles(
                  showTitles: true, interval: 2, reservedSize: 30,
                  getTitlesWidget: (v, _) => Text(v.toInt().toString(),
                      style: const TextStyle(fontSize: 10, color: Color(0xFF9CA3AF))),
                )),
                bottomTitles: AxisTitles(sideTitles: SideTitles(
                  showTitles: true, interval: 1,
                  getTitlesWidget: (v, _) {
                    final i = v.toInt();
                    if (i < 0 || i >= labels.length) return const SizedBox();
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(labels[i], style: const TextStyle(fontSize: 9, color: Color(0xFF9CA3AF))),
                    );
                  },
                )),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles:   const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => const Color(0xFF1A1A2E),
                  getTooltipItems: (touchedSpots) => touchedSpots.map((s) {
                    final entry = aggregated[s.spotIndex];
                    return LineTooltipItem(
                      '${s.y.toStringAsFixed(1)} kg\n${entry.label}',
                      const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                    );
                  }).toList(),
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: spots, isCurved: true,
                  color: const Color(0xFF8BC53F), barWidth: 2.5,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (s, _, __, i) {
                      final isLast = i == spots.length - 1;
                      return FlDotCirclePainter(
                        radius: isLast ? 5 : 3,
                        color: isLast ? const Color(0xFF8BC53F) : Colors.white,
                        strokeWidth: 2, strokeColor: const Color(0xFF8BC53F),
                      );
                    },
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      colors: [const Color(0xFF8BC53F).withOpacity(0.18), const Color(0xFF8BC53F).withOpacity(0.0)],
                    ),
                  ),
                ),
              ],
            )),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  //  DAILY MACROS SECTION
  // ─────────────────────────────────────────
  Widget _buildDailyMacrosSection() {
    const icons  = {'Calories': '🔥', 'Protein': '💪', 'Carbs': '🌾', 'Fat': '🥑'};
    const colors = {
      'Calories': Color(0xFF8BC53F),
      'Protein':  Color(0xFF6366F1),
      'Carbs':    Color(0xFFF59E0B),
      'Fat':      Color(0xFFEF4444),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Daily Macros',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _macros.map((m) {
              final selected = m == _selectedMacro;
              final color    = colors[m]!;
              return GestureDetector(
                onTap: () => setState(() => _selectedMacro = m),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: selected ? color.withOpacity(0.12) : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: selected ? color : const Color(0xFFE5E7EB), width: selected ? 1.5 : 1),
                  ),
                  child: Row(children: [
                    Text(icons[m]!, style: const TextStyle(fontSize: 14)),
                    const SizedBox(width: 6),
                    Text(m, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                        color: selected ? color : const Color(0xFF6B7280))),
                  ]),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────
  //  WEEKLY OVERVIEW CARD
  // ─────────────────────────────────────────
  Widget _buildWeeklyOverviewCard() {
    const macroColors = {
      'Calories': Color(0xFF8BC53F),
      'Protein':  Color(0xFF6366F1),
      'Carbs':    Color(0xFFF59E0B),
      'Fat':      Color(0xFFEF4444),
    };

    final color = macroColors[_selectedMacro]!;

    if (_analyticsLoading) {
      return Container(
        height: 200, alignment: Alignment.center,
        decoration: _cardDecoration(),
        child: const CircularProgressIndicator(color: Color(0xFF8BC53F)),
      );
    }

    final stats = _analyticsStats;
    if (stats == null || stats.dailyTrend.isEmpty) {
      return Container(
        height: 100, alignment: Alignment.center,
        decoration: _cardDecoration(),
        child: Text('No data for this period',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
      );
    }

    final aggregated = AnalyticsService.aggregateMacro(stats.dailyTrend, _selectedFilter, _selectedMacro);
    if (aggregated.isEmpty) return const SizedBox();

    final goal    = stats.targets.valueFor(_selectedMacro);
    final maxVal  = aggregated.map((e) => e.value).reduce((a, b) => a > b ? a : b);
    final chartMax = goal > 0
        ? (maxVal * 1.2).clamp(goal * 1.2, goal * 1.5)
        : maxVal * 1.3;

    final labels = aggregated.map((e) => e.label).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Weekly Overview',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
              Row(children: [
                Container(width: 12, height: 3, color: const Color(0xFF9CA3AF)),
                const SizedBox(width: 4),
                const Text('Goal', style: TextStyle(fontSize: 11, color: Color(0xFF9CA3AF))),
                const SizedBox(width: 12),
                Container(width: 12, height: 3, color: color),
                const SizedBox(width: 4),
                Text(_selectedMacro, style: TextStyle(fontSize: 11, color: color)),
              ]),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: BarChart(BarChartData(
              maxY: chartMax, minY: 0, groupsSpace: 12,
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => const Color(0xFF1A1A2E),
                  getTooltipItem: (group, _, rod, __) {
                    if (rod.toY == 0) return null;
                    return BarTooltipItem(
                      '${rod.toY.toInt()}\n${labels[group.x]}',
                      const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                    );
                  },
                ),
              ),
              gridData: FlGridData(
                show: true, drawVerticalLine: false,
                horizontalInterval: goal > 0 ? goal / 2 : chartMax / 4,
                getDrawingHorizontalLine: (v) {
                  if (goal > 0 && (v - goal).abs() < 1) {
                    return const FlLine(color: Color(0xFFBBBBBB), strokeWidth: 1, dashArray: [5, 4]);
                  }
                  return const FlLine(color: Color(0xFFF3F4F6), strokeWidth: 1);
                },
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (v, _) {
                    final i = v.toInt();
                    if (i < 0 || i >= labels.length) return const SizedBox();
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(labels[i], style: const TextStyle(fontSize: 10, color: Color(0xFF9CA3AF))),
                    );
                  },
                )),
                leftTitles: AxisTitles(sideTitles: SideTitles(
                  showTitles: true, reservedSize: 32,
                  interval: goal > 0 ? goal / 2 : chartMax / 4,
                  getTitlesWidget: (v, _) {
                    if (v == 0) return const SizedBox();
                    final label = v >= 1000 ? '${(v / 1000).toStringAsFixed(1)}k' : v.toInt().toString();
                    return Text(label, style: const TextStyle(fontSize: 9, color: Color(0xFF9CA3AF)));
                  },
                )),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles:   const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              barGroups: List.generate(aggregated.length, (i) {
                final val = aggregated[i].value;
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: val > 0 ? val : 0,
                      width: 28,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                      color: val > 0 ? color : const Color(0xFFF3F4F6),
                    ),
                  ],
                );
              }),
            )),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  //  HELPERS
  // ─────────────────────────────────────────
  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 3))],
  );
}

// ─────────────────────────────────────────
//  PROGRESS CURVE PAINTER
// ─────────────────────────────────────────
class _ProgressCurvePainter extends CustomPainter {
  final double progress;
  const _ProgressCurvePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final trackPaint = Paint()
      ..color = const Color(0xFFE8F5D4)
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..color = const Color(0xFF8BC53F)
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(0, size.height * 0.8);
    path.cubicTo(
      size.width * 0.3, size.height * 0.8,
      size.width * 0.5, size.height * 0.1,
      size.width,       size.height * 0.1,
    );

    final PathMetrics metrics = path.computeMetrics();
    final PathMetric metric   = metrics.first;

    canvas.drawPath(path, trackPaint);

    final progressPath = metric.extractPath(0, metric.length * progress);
    canvas.drawPath(progressPath, progressPaint);

    if (progress > 0) {
      final tangent = metric.getTangentForOffset(metric.length * progress);
      if (tangent != null) {
        canvas.drawCircle(tangent.position, 7,
            Paint()..color = const Color(0xFF8BC53F));
        canvas.drawCircle(tangent.position, 4,
            Paint()..color = Colors.white);
      }
    }
  }

  @override
  bool shouldRepaint(_ProgressCurvePainter old) => old.progress != progress;
}