import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/nutration/services/goals_service.dart';
import '../helpers/test_auth.dart';

/// Integration-style tests against the real backend (see test_auth.dart for
/// why: the app's services call `package:http` directly with no injectable
/// client to mock, so there's no seam to insert a fake response). Proves
/// caching not by counting network calls, but by `identical()` reference
/// checks: a cache hit returns the exact stored object; a miss constructs a
/// new one.
void main() {
  setUpAll(enableRealNetworkForTests);

  setUp(() async {
    GoalsService.clearCache();
    await signInTestUser();
  });

  test('getGoals caches — second call returns the identical instance, not just an equal one', () async {
    final service = GoalsService();
    final first = await service.getGoals();
    final second = await service.getGoals();

    expect(first, isNotNull);
    expect(identical(first, second), isTrue);
  });

  test('clearCache forces the next getGoals to hit the network again (new instance)', () async {
    final service = GoalsService();
    final first = await service.getGoals();
    GoalsService.clearCache();
    final second = await service.getGoals();

    expect(identical(first, second), isFalse);
  });

  test('updateGoals repopulates the cache with the updated value, not the stale one', () async {
    final service = GoalsService();
    final before = await service.getGoals();
    expect(before, isNotNull);

    final updated = await service.updateGoals(before!);
    expect(updated, isNotNull);

    final afterUpdate = await service.getGoals();
    expect(identical(afterUpdate, updated), isTrue,
        reason: 'updateGoals should leave the cache pointing at its own response');
  });

  test('recalculateGoals clears the cache so the next read is fresh', () async {
    final service = GoalsService();
    final before = await service.getGoals();
    expect(before, isNotNull);

    await service.recalculateGoals();
    final after = await service.getGoals();

    expect(identical(before, after), isFalse);
  });
}
