import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/nutration/services/user_settings_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
void main() {
  setUpAll(enableRealNetworkForTests);

  setUp(() async {
    UserSettingsService.clearCache();
    await signInTestUser();
  });

  test('getSettings caches — second call is the identical instance', () async {
    final service = UserSettingsService();
    final first = await service.getSettings();
    final second = await service.getSettings();

    expect(identical(first, second), isTrue);
  });

  test('clearCache forces a fresh fetch', () async {
    final service = UserSettingsService();
    final first = await service.getSettings();
    UserSettingsService.clearCache();
    final second = await service.getSettings();

    expect(identical(first, second), isFalse);
  });

  test('saveSettings repopulates the cache with the saved value', () async {
    final service = UserSettingsService();
    final before = await service.getSettings();

    final saved = await service.saveSettings(before);
    expect(saved, isNotNull);

    final after = await service.getSettings();
    expect(identical(after, saved), isTrue);
  });
}
