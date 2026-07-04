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
    GoalService2.clearCache();
    await signInTestUser();
  });

  test('getGoals caches — second call returns the identical instance', () async {
    final service = GoalService2();
    final first = await service.getGoals();
    final second = await service.getGoals();

    expect(identical(first, second), isTrue);
  });

  test('clearCache forces a fresh fetch', () async {
    final service = GoalService2();
    final first = await service.getGoals();
    GoalService2.clearCache();
    final second = await service.getGoals();

    expect(identical(first, second), isFalse);
  });

  test('updateGoals repopulates the cache with the updated value, not the stale one', () async {
    final service = GoalService2();
    final before = await service.getGoals();

    final updated = await service.updateGoals(before);
    final after = await service.getGoals();

    expect(identical(after, updated), isTrue,
        reason: 'updateGoals should leave the cache pointing at its own response');
  });

  test('recalculateGoals clears the cache so the next read is fresh', () async {
    final service = GoalService2();
    final before = await service.getGoals();

    await service.recalculateGoals();
    final after = await service.getGoals();

    expect(identical(before, after), isFalse);
  });
}
