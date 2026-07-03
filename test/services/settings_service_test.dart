import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/profile/services/settings_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
///
/// SettingsService is distinct from nutration/services/user_settings_service.dart's
/// UserSettingsService, but hits the same /api/users/me/settings endpoint.
void main() {
  setUpAll(enableRealNetworkForTests);

  setUp(() async {
    SettingsService.clearCache();
    await signInTestUser();
  });

  test('getSettings caches — second call returns the identical instance', () async {
    final service = SettingsService();
    final first = await service.getSettings();
    final second = await service.getSettings();

    expect(identical(first, second), isTrue);
  });

  test('clearCache forces a fresh fetch', () async {
    final service = SettingsService();
    final first = await service.getSettings();
    SettingsService.clearCache();
    final second = await service.getSettings();

    expect(identical(first, second), isFalse);
  });

  test('updateSettings repopulates the cache with the saved value', () async {
    final service = SettingsService();
    final before = await service.getSettings();

    final saved = await service.updateSettings(before);
    expect(saved, isNotNull);

    final after = await service.getSettings();
    expect(identical(after, saved), isTrue);
  });
}
