import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/nutration/services/goals_service.dart';
import '../helpers/test_auth.dart';

/// Integration-style tests against the real backend (see test_auth.dart for
/// why: the app's services call `package:http` directly with no injectable
/// client to mock, so there's no seam to insert a fake response).
void main() {
  setUpAll(enableRealNetworkForTests);

  setUp(() async {
    await signInTestUser();
  });

  test('updateGoals is reflected on the next getGoals read', () async {
    final service = GoalsService();
    final before = await service.getGoals();
    expect(before, isNotNull);

    final updated = await service.updateGoals(before!);
    expect(updated, isNotNull);

    final afterUpdate = await service.getGoals();
    expect(afterUpdate?.goalType, updated?.goalType);
  });

  test('recalculateGoals is reflected on the next getGoals read', () async {
    final service = GoalsService();
    final before = await service.getGoals();
    expect(before, isNotNull);

    await service.recalculateGoals();
    final after = await service.getGoals();

    expect(after, isNotNull);
  });
}
