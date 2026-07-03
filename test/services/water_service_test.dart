import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/nutration/services/water_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
///
/// Uses a fixed far-past date (never touched by the real app or other
/// tests). Unlike LogService/BodyService, addWater/removeWater don't
/// invalidate the cache — they write the server's fresh total straight
/// into it (see water_service.dart). There's no delete endpoint for water,
/// so cleanup is done by removing back out whatever amount was added.
void main() {
  setUpAll(enableRealNetworkForTests);
  final testDate = DateTime(2020, 6, 2);

  setUp(() async {
    WaterService.clearCache();
    await signInTestUser();
  });

  test('getWaterForDate caches — second call does not require a new network value', () async {
    final service = WaterService();
    final first = await service.getWaterForDate(testDate);
    final second = await service.getWaterForDate(testDate);

    expect(first, second);
  });

  test('addWater writes the response total directly into the cache', () async {
    final service = WaterService();
    final before = await service.getWaterForDate(testDate);

    final newTotal = await service.addWater(testDate, 250);
    expect(newTotal, isNotNull);
    expect(newTotal, before + 250);

    try {
      final cached = await service.getWaterForDate(testDate);
      expect(cached, newTotal,
          reason: 'getWaterForDate should read the value addWater already wrote into the cache');
    } finally {
      await service.removeWater(testDate, 250);
    }
  });

  test('removeWater writes the response total directly into the cache', () async {
    final service = WaterService();
    await service.addWater(testDate, 300);

    final afterRemove = await service.removeWater(testDate, 300);
    expect(afterRemove, isNotNull);

    final cached = await service.getWaterForDate(testDate);
    expect(cached, afterRemove);
  });
}
