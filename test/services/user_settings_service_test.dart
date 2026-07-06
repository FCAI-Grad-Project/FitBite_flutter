import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/nutration/services/user_settings_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
void main() {
  setUpAll(enableRealNetworkForTests);

  setUp(() async {
    await signInTestUser();
  });

  test('saveSettings is reflected on the next getSettings read', () async {
    final service = UserSettingsService();
    final before = await service.getSettings();

    final saved = await service.saveSettings(before);
    expect(saved, isNotNull);

    final after = await service.getSettings();
    expect(after.cupSizeMl, saved!.cupSizeMl);
  });
}
