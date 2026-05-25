import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';

class UserGoals {
  final String goalType;
  final double? targetWeight;
  final String? dietaryType;

  const UserGoals({
    required this.goalType,
    this.targetWeight,
    this.dietaryType,
  });

  static const UserGoals defaults = UserGoals(goalType: 'MAINTAIN');

  factory UserGoals.fromJson(Map<String, dynamic> j) => UserGoals(
        goalType:     j['goal_type']?.toString() ?? 'MAINTAIN',
        targetWeight: (j['target_weight'] as num?)?.toDouble(),
        dietaryType:  j['dietary_type']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'goal_type': goalType,
        if (targetWeight != null) 'target_weight': targetWeight,
        if (dietaryType != null) 'dietary_type': dietaryType,
      };

  // Maps goal_type to a calorie offset from TDEE
  double get calorieOffset {
    switch (goalType.toUpperCase()) {
      case 'LOSE_WEIGHT':
        return -400;
      case 'GAIN_MUSCLE':
      case 'GAIN_WEIGHT':
        return 400;
      default:
        return 0;
    }
  }
}

class GoalsService {
  final String _base = ApiConstants.baseUrl;

  bool _ok(int code) => code >= 200 && code < 300;

  Future<UserGoals?> getGoals() async {
    try {
      final r = await ApiClient.get(Uri.parse('$_base/api/users/me/goals'));
      debugPrint('getGoals ${r.statusCode}: ${r.body}');
      if (_ok(r.statusCode)) {
        final data = jsonDecode(r.body)['data'];
        if (data == null) return null;
        return UserGoals.fromJson(data as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('GoalsService.getGoals: $e');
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
        if (data == null) return goals;
        return UserGoals.fromJson(data as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('GoalsService.updateGoals: $e');
    }
    return null;
  }
}
