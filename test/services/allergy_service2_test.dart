import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/profile/services/profile_service.dart';
import 'package:app/core/constants/api_constants.dart';
import 'package:app/core/services/api_client.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
///
/// AllergyService2.commonAllergies hardcodes IDs from some earlier seed run
/// that no longer match this database (adding one 404s with a foreign-key
/// error) — so this fetches a real ID from GET /api/users/allergies (the
/// catalog endpoint the app itself doesn't currently call) instead of
/// trusting that hardcoded list. The chosen allergy is normalized back to
/// "not present" both before and after the test so it doesn't depend on —
/// or permanently change — the seeded account's prior state.
Future<String> _fetchRealAllergyId() async {
  final uri = Uri.parse('${ApiConstants.baseUrl}/api/users/allergies');
  final r = await ApiClient.get(uri);
  final body = jsonDecode(r.body) as Map<String, dynamic>;
  final list = (body['data'] as Map<String, dynamic>)['allergies'] as List;
  return (list.first as Map<String, dynamic>)['id'] as String;
}

void main() {
  setUpAll(enableRealNetworkForTests);
  late String allergyId;

  setUp(() async {
    AllergyService2.clearCache();
    await signInTestUser();
    allergyId = await _fetchRealAllergyId();
  });

  test('getAllergies caches — second call returns the identical instance', () async {
    final service = AllergyService2();
    final first = await service.getAllergies();
    final second = await service.getAllergies();

    expect(identical(first, second), isTrue);
  });

  test('clearCache forces a fresh fetch', () async {
    final service = AllergyService2();
    final first = await service.getAllergies();
    AllergyService2.clearCache();
    final second = await service.getAllergies();

    expect(identical(first, second), isFalse);
  });

  test('addAllergy/removeAllergy invalidate the cache', () async {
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
