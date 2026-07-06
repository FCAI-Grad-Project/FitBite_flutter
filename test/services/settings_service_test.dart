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
    await signInTestUser();
  });

  test('updateSettings is reflected on the next getSettings read', () async {
    final service = SettingsService();
    final before = await service.getSettings();

    final saved = await service.updateSettings(before);
    expect(saved, isNotNull);

    final after = await service.getSettings();
    expect(after.notificationsEnabled, saved!.notificationsEnabled);
  });
}
