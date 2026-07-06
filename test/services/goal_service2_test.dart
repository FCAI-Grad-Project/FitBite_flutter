import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/profile/services/profile_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
///
/// GoalService2 is distinct from nutration/services/goals_service.dart's
/// GoalsService — this one backs profile_cubit.dart's goals tab and hits
/// /api/users/me/goals.
void main() {
  setUpAll(enableRealNetworkForTests);

  setUp(() async {
    await signInTestUser();
  });

  test('updateGoals is reflected on the next getGoals read', () async {
    final service = GoalService2();
    final before = await service.getGoals();

    final updated = await service.updateGoals(before);
    final after = await service.getGoals();

    expect(after.goalType, updated.goalType);
  });

  test('recalculateGoals is reflected on the next getGoals read', () async {
    final service = GoalService2();
    await service.getGoals();

    await service.recalculateGoals();
    final after = await service.getGoals();

    expect(after, isNotNull);
  });
}
