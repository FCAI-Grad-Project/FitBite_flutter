import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';
import '../../profile/services/profile_service.dart' show GoalService2;

class UserGoals {
  final String goalType;
  final double? targetWeight;
  final double? startWeight;
  final String? dietaryType;
  final int? calorieGoal;
  final double? proteinGoal;
  final double? fatGoal;
  final double? carbGoal;
  final double? tdeeEstimate;

  const UserGoals({
    required this.goalType,
    this.targetWeight,
    this.startWeight,
    this.dietaryType,
    this.calorieGoal,
    this.proteinGoal,
    this.fatGoal,
    this.carbGoal,
    this.tdeeEstimate,
  });

  static const UserGoals defaults = UserGoals(goalType: 'MAINTAIN');

  factory UserGoals.fromJson(Map<String, dynamic> j) {
    num? firstNum(List<String> keys) {
      for (final k in keys) {
        final v = j[k];
        if (v is num) return v;
      }
      return null;
    }

    return UserGoals(
      goalType:     j['goal_type']?.toString() ?? 'MAINTAIN',
      targetWeight: (j['target_weight'] as num?)?.toDouble(),
      startWeight:  (j['start_weight']  as num?)?.toDouble(),
      dietaryType:  j['dietary_type']?.toString(),
      calorieGoal:  firstNum(['daily_calorie_target', 'calorie_goal', 'daily_calories'])?.toInt(),
      proteinGoal:  firstNum(['daily_protein_target', 'protein_goal', 'daily_protein'])?.toDouble(),
      fatGoal:      firstNum(['daily_fat_target',     'fat_goal',     'daily_fat'])?.toDouble(),
      carbGoal:     firstNum(['daily_carb_target',    'carb_goal',    'daily_carbs'])?.toDouble(),
      tdeeEstimate: firstNum(['tdee_estimate',         'tdee'])?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'goal_type': goalType,
        if (targetWeight != null) 'target_weight': targetWeight,
        if (proteinGoal != null) 'daily_protein_target': proteinGoal,
        if (carbGoal != null)    'daily_carb_target': carbGoal,
        if (fatGoal != null)     'daily_fat_target': fatGoal,
      };
}

class GoalsService {
  final String _base = ApiConstants.baseUrl;

  // Goals are read independently by Home, meal plan, see-nutrition, and the
  // edit-goal screen. They only ever change through updateGoals/
  // recalculateGoals below, both in this same class, so a simple
  // app-session cache invalidated on those two writes is safe.
  static UserGoals? _cached;

  static void clearCache() => _cached = null;

  bool _ok(int code) => code >= 200 && code < 300;

  Future<UserGoals?> getGoals() async {
    if (_cached != null) return _cached;
    try {
      final r = await ApiClient.get(Uri.parse('$_base/api/users/me/goals'));
      debugPrint('getGoals ${r.statusCode}: ${r.body}');
      if (_ok(r.statusCode)) {
        final data = jsonDecode(r.body)['data'];
        if (data == null) return null;
        final goals = UserGoals.fromJson(data as Map<String, dynamic>);
        _cached = goals;
        return goals;
      }
    } catch (e) {
      debugPrint('GoalsService.getGoals: $e');
    }
    return null;
  }

  Future<UserGoals?> recalculateGoals() async {
    try {
      final r = await ApiClient.post(Uri.parse('$_base/api/users/me/goals/recalculate'));
      debugPrint('recalculateGoals ${r.statusCode}: ${r.body}');
      if (_ok(r.statusCode)) {
        final goalsData = jsonDecode(r.body)['data']?['goals'];
        if (goalsData == null) return null;
        final goals = UserGoals.fromJson(goalsData as Map<String, dynamic>);
        _cached = goals;
        // GoalService2 (profile module) duplicates this same /me/goals
        // resource behind its own static cache for the Profile screens.
        // Without this, Profile kept showing pre-recalculate goals until
        // logout cleared every cache.
        GoalService2.clearCache();
        return goals;
      }
    } catch (e) {
      debugPrint('GoalsService.recalculateGoals: $e');
    }
    return null;
  }

  Future<UserGoals?> updateGoals(UserGoals goals) async {
    try {
      final r = await ApiClient.put(
        Uri.parse('$_base/api/users/me/goals'),
        body: jsonEncode(goals.toJson()),
      );
      debugPrint('updateGoals ${r.statusCode}: ${r.body}');
      if (_ok(r.statusCode)) {
        final body = jsonDecode(r.body);
        final data = body['data'];
        final updated = data == null ? goals : UserGoals.fromJson(data as Map<String, dynamic>);
        _cached = updated;
        // See recalculateGoals above — same cross-module cache duplication.
        GoalService2.clearCache();
        return updated;
      }
    } catch (e) {
      debugPrint('GoalsService.updateGoals: $e');
    }
    return null;
  }
}
