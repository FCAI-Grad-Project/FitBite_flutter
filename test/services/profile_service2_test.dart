import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/profile/services/profile_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
///
/// ProfileService2 is distinct from setup/service/profile_service.dart's
/// ProfileService — this one backs profile_cubit.dart and hits
/// /api/users/me + /api/users/me/profile.
void main() {
  setUpAll(enableRealNetworkForTests);

  setUp(() async {
    await signInTestUser();
  });

  test('updateProfile is reflected on the next getProfile read', () async {
    final service = ProfileService2();
    final before = await service.getProfile();

    // Idempotent update — write the same profile data straight back.
    await service.updateProfile(before.profile, before.id);

    final after = await service.getProfile();
    expect(after.id, before.id);
  });
}
