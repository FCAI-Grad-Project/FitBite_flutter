import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/setup/service/profile_service.dart';
import 'package:app/features/profile/services/profile_service.dart' show AllergyService2;
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
///
/// This is the setup/onboarding flow's AllergyService — a separate class
/// from features/profile/services/profile_service.dart's AllergyService2,
/// but it had the identical bug: commonAllergies hardcoded IDs from an old
/// seed run that don't match the live DB, so submitProfile()'s addAllergy
/// calls 404'd with a foreign-key error for any allergy picked during
/// onboarding. getAllergyCatalog() fixes it the same way: fetch real IDs
/// from GET /api/users/allergies instead of trusting the hardcoded list.
void main() {
  setUpAll(enableRealNetworkForTests);

  setUp(() async {
    await signInTestUser();
  });

  test('getAllergyCatalog returns real allergies with valid, current IDs', () async {
    final service = AllergyService();
    final catalog = await service.getAllergyCatalog();

    expect(catalog, isNotEmpty);
    expect(catalog.first['id'], isNotEmpty);
    expect(catalog.first['name'], isNotEmpty);
  });

  test('getAllergyIdByName resolves to a real ID once the catalog has loaded, not the stale hardcoded one', () async {
    final service = AllergyService();
    final catalog = await service.getAllergyCatalog();
    final gluten = catalog.firstWhere((a) => a['name'] == 'Gluten');

    final resolvedId = AllergyService.getAllergyIdByName('Gluten');

    expect(resolvedId, gluten['id']);
    expect(resolvedId, isNot('cmqpcvqfe000b4eqwhkvgi502'),
        reason: 'must resolve to the live catalog ID, not the old hardcoded fallback');
  });

  test('addAllergy with a catalog-resolved ID actually succeeds against the real backend', () async {
    final service = AllergyService();
    // AllergyService (setup flow) only ever adds during onboarding — it has
    // no removeAllergy of its own, so cleanup goes through AllergyService2
    // (profile-edit flow), which hits the same DELETE endpoint.
    final cleanupService = AllergyService2();
    final catalog = await service.getAllergyCatalog();
    final allergyId = catalog.first['id']!;

    // Best-effort cleanup in case a previous failed run left this added.
    try {
      await cleanupService.removeAllergy(allergyId);
    } catch (_) {}

    await service.addAllergy(allergyId, 'MEDIUM');

    await cleanupService.removeAllergy(allergyId);
  });
}
