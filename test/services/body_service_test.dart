import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/nutration/services/body_service.dart';
import '../helpers/test_auth.dart';

/// See goals_service_test.dart for the real-network-in-flutter-test setup.
///
/// Uses a fixed far-past date (never touched by the real app or other
/// tests) so these tests don't pollute the seeded account's real body-log
/// history, and clean up whatever they create. A not-found day caches as
/// `null` (via `containsKey`, not a null-check), so cross-date comparisons
/// need at least one real entry to avoid `identical(null, null)` false
/// positives — each test creates one first.
void main() {
  setUpAll(enableRealNetworkForTests);
  final testDate = DateTime(2020, 6, 1);
  late BodyService service;
  late String bodyLogId;

  setUp(() async {
    BodyService.clearCache();
    await signInTestUser();
    service = BodyService();

    final created = await service.createBodyLog(testDate, 70.0, 175.0, 80.0);
    bodyLogId = created!.id;
    BodyService.clearCache();
  });

  tearDown(() async {
    await service.deleteBodyLog(testDate, bodyLogId);
  });

  test('getBodyForDate caches per date — same date returns the identical instance', () async {
    final first = await service.getBodyForDate(testDate);
    final second = await service.getBodyForDate(testDate);

    expect(first, isNotNull);
    expect(identical(first, second), isTrue);
  });

  test('a different date is a separate cache entry (not the same instance)', () async {
    // Note: the backend's body-log query appears to return the most recent
    // measurement regardless of the requested date once one exists, rather
    // than strictly filtering to that day — so this doesn't assert on the
    // *content* for the other date, only that the client caches per literal
    // date key and doesn't hand back the exact same cached object.
    final day1 = await service.getBodyForDate(testDate);
    final day2 = await service.getBodyForDate(testDate.add(const Duration(days: 1)));

    expect(day1, isNotNull);
    expect(identical(day1, day2), isFalse);
  });

  test('updateBodyLog/deleteBodyLog invalidate that date\'s cache', () async {
    final before = await service.getBodyForDate(testDate);
    expect(before, isNotNull);

    final updated = await service.updateBodyLog(testDate, bodyLogId,
        weightKg: 71.0, heightCm: 175.0, waistCm: 80.0);
    expect(updated, isNotNull);

    final afterUpdate = await service.getBodyForDate(testDate);
    expect(afterUpdate!.weightKg, 71.0);
    expect(identical(before, afterUpdate), isFalse,
        reason: 'updating must invalidate the stale cached entry');

    await service.deleteBodyLog(testDate, bodyLogId);
    final afterDelete = await service.getBodyForDate(testDate);
    expect(afterDelete, isNull,
        reason: 'deleting must invalidate the cache too, not leave the old entry cached');
  });
}
