import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/nutration/services/water_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
///
/// Uses a fixed far-past date (never touched by the real app or other
/// tests). There's no delete endpoint for water, so cleanup is done by
/// removing back out whatever amount was added.
void main() {
  setUpAll(enableRealNetworkForTests);
  final testDate = DateTime(2020, 6, 2);

  setUp(() async {
    await signInTestUser();
  });

  test('addWater is reflected on the next getWaterForDate read', () async {
    final service = WaterService();
    final before = await service.getWaterForDate(testDate);

    final newTotal = await service.addWater(testDate, 250);
    expect(newTotal, isNotNull);
    expect(newTotal, before + 250);

    try {
      final afterAdd = await service.getWaterForDate(testDate);
      expect(afterAdd, newTotal);
    } finally {
      await service.removeWater(testDate, 250);
    }
  });

  test('removeWater is reflected on the next getWaterForDate read', () async {
    final service = WaterService();
    await service.addWater(testDate, 300);

    final afterRemove = await service.removeWater(testDate, 300);
    expect(afterRemove, isNotNull);

    final afterRead = await service.getWaterForDate(testDate);
    expect(afterRead, afterRemove);
  });
}
