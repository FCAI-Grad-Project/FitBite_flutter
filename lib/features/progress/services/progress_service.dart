// goal_status_service.dart

import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';

class GoalStatus {
  final String goalType;
  final double currentWeight;
  final double targetWeight;
  final double goalProgressPct;
  final String statusLabel;
  final double tdeeEstimate;
  final int dailyCalorieTarget;
  final double adaptationConfidence;
  final bool plateauDetected;
  final int streakDays;
  final int daysUntilNextAdaptation;

  const GoalStatus({
    required this.goalType,
    required this.currentWeight,
    required this.targetWeight,
    required this.goalProgressPct,
    required this.statusLabel,
    required this.tdeeEstimate,
    required this.dailyCalorieTarget,
    required this.adaptationConfidence,
    required this.plateauDetected,
    required this.streakDays,
    required this.daysUntilNextAdaptation,
  });

  factory GoalStatus.fromJson(Map<String, dynamic> j) => GoalStatus(
    goalType:                j['goal_type']?.toString() ?? 'MAINTAIN',
    currentWeight:           (j['current_weight'] as num?)?.toDouble() ?? 0,
    targetWeight:            (j['target_weight'] as num?)?.toDouble() ?? 0,
    goalProgressPct:         (j['goal_progress_pct'] as num?)?.toDouble() ?? 0,
    statusLabel:             j['status_label']?.toString() ?? '',
    tdeeEstimate:            (j['tdee_estimate'] as num?)?.toDouble() ?? 0,
    dailyCalorieTarget:      (j['daily_calorie_target'] as num?)?.toInt() ?? 0,
    adaptationConfidence:    (j['adaptation_confidence'] as num?)?.toDouble() ?? 0,
    plateauDetected:         j['plateau_detected'] as bool? ?? false,
    streakDays:              (j['streak_days'] as num?)?.toInt() ?? 0,
    daysUntilNextAdaptation: (j['days_until_next_adaptation'] as num?)?.toInt() ?? 0,
  );
}

class GoalStatusService {
  final String _base = ApiConstants.baseUrl;

  Future<GoalStatus?> getGoalStatus() async {
    try {
      final r = await ApiClient.get(Uri.parse('$_base/api/users/me/goals/status'));
      debugPrint('getGoalStatus ${r.statusCode}: ${r.body}');
      if (r.statusCode >= 200 && r.statusCode < 300) {
        final data = jsonDecode(r.body)['data'];
        if (data == null) return null;
        return GoalStatus.fromJson(data as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('GoalStatusService: $e');
    }
    return null;
  }
}


// ─── Models ───────────────────────────────────────────────────────────────────

class WeightDataPoint {
  final DateTime date;
  final double weightKg;
  const WeightDataPoint({required this.date, required this.weightKg});

  factory WeightDataPoint.fromJson(Map<String, dynamic> j) => WeightDataPoint(
    date: DateTime.parse(j['date'] as String),
    weightKg: (j['weight_kg'] as num).toDouble(),
  );
}

class DailyTrendPoint {
  final DateTime date;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  const DailyTrendPoint({
    required this.date,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  factory DailyTrendPoint.fromJson(Map<String, dynamic> j) => DailyTrendPoint(
    date: DateTime.parse(j['date'] as String),
    calories: (j['calories'] as num?)?.toDouble() ?? 0,
    protein: (j['protein'] as num?)?.toDouble() ?? 0,
    carbs: (j['carbs'] as num?)?.toDouble() ?? 0,
    fat: (j['fat'] as num?)?.toDouble() ?? 0,
  );

  double valueFor(String macro) {
    switch (macro) {
      case 'Calories': return calories;
      case 'Protein':  return protein;
      case 'Carbs':    return carbs;
      case 'Fat':      return fat;
      default:         return 0;
    }
  }
}

class AnalyticsAverages {
  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  const AnalyticsAverages({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  factory AnalyticsAverages.fromJson(Map<String, dynamic> j) => AnalyticsAverages(
    calories: (j['calories'] as num?)?.toDouble() ?? 0,
    protein:  (j['protein']  as num?)?.toDouble() ?? 0,
    carbs:    (j['carbs']    as num?)?.toDouble() ?? 0,
    fat:      (j['fat']      as num?)?.toDouble() ?? 0,
  );

  double valueFor(String macro) {
    switch (macro) {
      case 'Calories': return calories;
      case 'Protein':  return protein;
      case 'Carbs':    return carbs;
      case 'Fat':      return fat;
      default:         return 0;
    }
  }
}

class AnalyticsTargets {
  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  const AnalyticsTargets({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  factory AnalyticsTargets.fromJson(Map<String, dynamic> j) => AnalyticsTargets(
    calories: (j['daily_calorie_target'] as num?)?.toDouble() ?? 0,
    protein:  (j['daily_protein_target'] as num?)?.toDouble() ?? 0,
    carbs:    (j['daily_carb_target']    as num?)?.toDouble() ?? 0,
    fat:      (j['daily_fat_target']     as num?)?.toDouble() ?? 0,
  );

  double valueFor(String macro) {
    switch (macro) {
      case 'Calories': return calories;
      case 'Protein':  return protein;
      case 'Carbs':    return carbs;
      case 'Fat':      return fat;
      default:         return 0;
    }
  }
}

class AnalyticsStats {
  final List<WeightDataPoint> weightDataPoints;
  final double weightChangeKg;
  final List<DailyTrendPoint> dailyTrend;
  final AnalyticsAverages averages;
  final AnalyticsTargets targets;

  const AnalyticsStats({
    required this.weightDataPoints,
    required this.weightChangeKg,
    required this.dailyTrend,
    required this.averages,
    required this.targets,
  });

  factory AnalyticsStats.fromJson(Map<String, dynamic> j) {
    final weightTrend = j['weight_trend'] as Map<String, dynamic>? ?? {};
    final dataPointsRaw = weightTrend['data_points'] as List? ?? [];
    final dailyTrendRaw = j['daily_trend'] as List? ?? [];

    return AnalyticsStats(
      weightDataPoints: dataPointsRaw
          .map((e) => WeightDataPoint.fromJson(e as Map<String, dynamic>))
          .toList(),
      weightChangeKg: (weightTrend['change_kg'] as num?)?.toDouble() ?? 0,
      dailyTrend: dailyTrendRaw
          .map((e) => DailyTrendPoint.fromJson(e as Map<String, dynamic>))
          .toList(),
      averages: AnalyticsAverages.fromJson(j['averages'] as Map<String, dynamic>? ?? {}),
      targets: AnalyticsTargets.fromJson(j['targets'] as Map<String, dynamic>? ?? {}),
    );
  }
}

// ─── Aggregation helpers (used by widgets) ────────────────────────────────────

class AggregatedPoint {
  final String label;
  final double value;
  const AggregatedPoint({required this.label, required this.value});
}

// ─── Service ──────────────────────────────────────────────────────────────────

class AnalyticsService {
  final String _base = ApiConstants.baseUrl;

  bool _ok(int code) => code >= 200 && code < 300;

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// GET /api/analytics/stats?from=FROM&to=TO
  Future<AnalyticsStats?> getStats({
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      final uri = Uri.parse('$_base/api/analytics/stats').replace(
        queryParameters: {'from': _fmt(from), 'to': _fmt(to)},
      );
      final r = await ApiClient.get(uri);
      debugPrint('getAnalyticsStats ${r.statusCode}: ${r.body}');
      if (_ok(r.statusCode)) {
        final data = jsonDecode(r.body)['data'];
        if (data == null) return null;
        return AnalyticsStats.fromJson(data as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('AnalyticsService.getStats: $e');
    }
    return null;
  }

  // ─── Date range helpers ────────────────────────────────────────────────────

  /// بترجع from/to بناءً على اختيار الفلتر
  static ({DateTime from, DateTime to}) dateRangeFor(String filter) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return switch (filter) {
      '1W'  => (from: today.subtract(const Duration(days: 6)),  to: today),
      '1M'  => (from: DateTime(today.year, today.month - 1, today.day), to: today),
      '3M'  => (from: DateTime(today.year, today.month - 3, today.day), to: today),
      '6M'  => (from: DateTime(today.year, today.month - 6, today.day), to: today),
      _     => (from: today.subtract(const Duration(days: 6)),  to: today),
    };
  }

  // ─── Weight aggregation ────────────────────────────────────────────────────

  /// بتجمّع data points حسب الفلتر وترجع قائمة للرسم
  static List<AggregatedPoint> aggregateWeight(
      List<WeightDataPoint> points,
      String filter,
      ) {
    if (points.isEmpty) return [];

    if (filter == '1W') {
      // كل يوم على حدة - label = Mon/Tue/...
      return points.map((p) {
        const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        return AggregatedPoint(
          label: days[p.date.weekday - 1],
          value: p.weightKg,
        );
      }).toList();
    }

    if (filter == '1M') {
      // تجميع per week - label = W1/W2/...
      return _groupBy(points, (p) {
        final weekNum = ((p.date.day - 1) ~/ 7) + 1;
        return 'W$weekNum';
      }, (p) => p.weightKg);
    }

    // 3M / 6M → تجميع per month - label = Jun/Jul/...
    return _groupBy(points, (p) {
      const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return months[p.date.month - 1];
    }, (p) => p.weightKg);
  }

  // ─── Macro aggregation ─────────────────────────────────────────────────────

  /// بتجمّع daily trend حسب الفلتر والـ macro المختار
  static List<AggregatedPoint> aggregateMacro(
      List<DailyTrendPoint> trend,
      String filter,
      String macro,
      ) {
    if (trend.isEmpty) return [];

    if (filter == '1W') {
      const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return trend.map((p) => AggregatedPoint(
        label: days[p.date.weekday - 1],
        value: p.valueFor(macro),
      )).toList();
    }

    if (filter == '1M') {
      return _groupBy(trend, (p) {
        final weekNum = ((p.date.day - 1) ~/ 7) + 1;
        return 'W$weekNum';
      }, (p) => p.valueFor(macro));
    }

    return _groupBy(trend, (p) {
      const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return months[p.date.month - 1];
    }, (p) => p.valueFor(macro));
  }

  // ─── Private helper ────────────────────────────────────────────────────────

  static List<AggregatedPoint> _groupBy<T>(
      List<T> items,
      String Function(T) keyFn,
      double Function(T) valueFn,
      ) {
    final Map<String, List<double>> groups = {};
    final List<String> order = [];

    for (final item in items) {
      final key = keyFn(item);
      if (!groups.containsKey(key)) {
        groups[key] = [];
        order.add(key);
      }
      groups[key]!.add(valueFn(item));
    }

    return order.map((key) {
      final vals = groups[key]!;
      final avg = vals.reduce((a, b) => a + b) / vals.length;
      return AggregatedPoint(label: key, value: avg);
    }).toList();
  }
}