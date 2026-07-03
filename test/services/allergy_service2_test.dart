import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/profile/services/profile_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
///
/// AllergyService2.commonAllergies hardcoded IDs from an old seed run that
/// no longer match this database (adding one 404'd with a foreign-key
/// error) — getAllergyCatalog() fixes that by fetching the live catalog
/// from GET /api/users/allergies instead, so the IDs are always correct.
/// The allergy picked from that catalog is normalized back to "not
/// present" both before and after the add/remove test so it doesn't
/// depend on — or permanently change — the seeded account's prior state.
void main() {
  setUpAll(enableRealNetworkForTests);
  late String allergyId;

  setUp(() async {
    AllergyService2.clearCache();
    await signInTestUser();
    final catalog = await AllergyService2().getAllergyCatalog();
    allergyId = catalog.first.id;
  });

  test('getAllergyCatalog caches — second call returns the identical instance', () async {
    final service = AllergyService2();
    final first = await service.getAllergyCatalog();
    final second = await service.getAllergyCatalog();

    expect(first, isNotEmpty);
    expect(identical(first, second), isTrue);
  });

  test('getAllergies caches — second call returns the identical instance', () async {
    final service = AllergyService2();
    final first = await service.getAllergies();
    final second = await service.getAllergies();

    expect(identical(first, second), isTrue);
  });

  test('clearCache forces a fresh fetch of both getAllergies and getAllergyCatalog', () async {
    final service = AllergyService2();
    final firstAllergies = await service.getAllergies();
    final firstCatalog = await service.getAllergyCatalog();

    AllergyService2.clearCache();

    final secondAllergies = await service.getAllergies();
    final secondCatalog = await service.getAllergyCatalog();

    expect(identical(firstAllergies, secondAllergies), isFalse);
    expect(identical(firstCatalog, secondCatalog), isFalse);
  });

  test('addAllergy/removeAllergy invalidate the cache, using a real catalog ID', () async {
    final service = AllergyService2();

    final startState = await service.getAllergies();
    if (startState.any((a) => a.allergy.id == allergyId)) {
      await service.removeAllergy(allergyId);
    }

    final before = await service.getAllergies();
    expect(before.any((a) => a.allergy.id == allergyId), isFalse);

    await service.addAllergy(allergyId, 'LOW');
    final afterAdd = await service.getAllergies();
    expect(identical(before, afterAdd), isFalse,
        reason: 'adding an allergy must invalidate the cached list');
    expect(afterAdd.any((a) => a.allergy.id == allergyId), isTrue);

    await service.removeAllergy(allergyId);
    final afterRemove = await service.getAllergies();
    expect(identical(afterAdd, afterRemove), isFalse,
        reason: 'removing an allergy must invalidate the cached list too');
    expect(afterRemove.any((a) => a.allergy.id == allergyId), isFalse);
  });
}
