import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/nutration/services/body_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
///
/// Uses a fixed far-past date (never touched by the real app or other
/// tests) so these tests don't pollute the seeded account's real body-log
/// history, and clean up whatever they create.
void main() {
  setUpAll(enableRealNetworkForTests);
  final testDate = DateTime(2020, 6, 1);
  late BodyService service;
  late String bodyLogId;

  setUp(() async {
    await signInTestUser();
    service = BodyService();

    final created = await service.createBodyLog(testDate, 70.0, 175.0, 80.0);
    bodyLogId = created!.id;
  });

  tearDown(() async {
    await service.deleteBodyLog(testDate, bodyLogId);
  });

  test('updateBodyLog/deleteBodyLog are reflected on the next read', () async {
    final before = await service.getBodyForDate(testDate);
    expect(before, isNotNull);

    final updated = await service.updateBodyLog(testDate, bodyLogId,
        weightKg: 71.0, heightCm: 175.0, waistCm: 80.0);
    expect(updated, isNotNull);

    final afterUpdate = await service.getBodyForDate(testDate);
    expect(afterUpdate!.weightKg, 71.0);

    await service.deleteBodyLog(testDate, bodyLogId);
    final afterDelete = await service.getBodyForDate(testDate);
    expect(afterDelete, isNull);
  });
}
