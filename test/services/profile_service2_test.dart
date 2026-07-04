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
    ProfileService2.clearCache();
    await signInTestUser();
  });

  test('getProfile caches — second call returns the identical instance', () async {
    final service = ProfileService2();
    final first = await service.getProfile();
    final second = await service.getProfile();

    expect(identical(first, second), isTrue);
  });

  test('clearCache forces a fresh fetch', () async {
    final service = ProfileService2();
    final first = await service.getProfile();
    ProfileService2.clearCache();
    final second = await service.getProfile();

    expect(identical(first, second), isFalse);
  });

  test('updateProfile invalidates the cache so the next getProfile is fresh', () async {
    final service = ProfileService2();
    final before = await service.getProfile();

    // Idempotent update — write the same profile data straight back.
    await service.updateProfile(before.profile, before.id);

    final after = await service.getProfile();
    expect(identical(before, after), isFalse,
        reason: 'updateProfile nulls the cache, so the next read must hit the network again');
  });
}
