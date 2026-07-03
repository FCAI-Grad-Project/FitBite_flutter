import 'package:flutter_test/flutter_test.dart';
import 'package:app/core/services/dashboard_preload_cache.dart';
import 'package:app/features/nutration/services/user_settings_service.dart';
import 'package:app/features/nutration/services/goals_service.dart';
import 'package:app/features/nutration/services/body_service.dart';
import 'package:app/features/setup/models/profile_models.dart';

UserProfileData _fakeProfile() => UserProfileData(
      imageUrl: null,
      name: 'Test User',
      weight: 70,
      height: 175,
      waistCm: 90,
    );

void main() {
  // DashboardPreloadCache is a pure in-memory store/take mechanism — no
  // network or Flutter binding needed, so these run instantly.
  setUp(() => DashboardPreloadCache.clear());

  group('DashboardPreloadCache', () {
    test('take* returns null before anything is stored', () {
      final today = DateTime(2026, 1, 1);
      expect(DashboardPreloadCache.takeLog(today), isNull);
      expect(DashboardPreloadCache.takeWater(today), isNull);
      expect(DashboardPreloadCache.takeSettings(), isNull);
      expect(DashboardPreloadCache.takeProfileBundle(today), isNull);
    });

    test('each take* getter is one-shot: consumes its slot on first read', () {
      final today = DateTime(2026, 1, 1);
      DashboardPreloadCache.store(
        date: today,
        log: const {'ok': true},
        waterMl: 500,
        settings: UserSettings.defaults,
        profile: _fakeProfile(),
      );

      expect(DashboardPreloadCache.takeLog(today), isNotNull);
      expect(DashboardPreloadCache.takeLog(today), isNull, reason: 'second take should be empty');

      expect(DashboardPreloadCache.takeWater(today), 500);
      expect(DashboardPreloadCache.takeWater(today), isNull);

      expect(DashboardPreloadCache.takeSettings(), isNotNull);
      expect(DashboardPreloadCache.takeSettings(), isNull);
    });

    test('takeLog/takeWater return null for a different date than stored', () {
      final stored = DateTime(2026, 1, 1);
      final other = DateTime(2026, 1, 2);
      DashboardPreloadCache.store(
        date: stored,
        log: const {'ok': true},
        waterMl: 250,
        settings: UserSettings.defaults,
        profile: _fakeProfile(),
      );

      expect(DashboardPreloadCache.takeLog(other), isNull);
      expect(DashboardPreloadCache.takeWater(other), isNull);
      // The mismatched-date reads must not have consumed the slots either.
      expect(DashboardPreloadCache.takeLog(stored), isNotNull);
    });

    test('takeProfileBundle only serves profile+goals+body together, and only once', () {
      final today = DateTime(2026, 1, 1);
      final profile = _fakeProfile();
      const goals = UserGoals(goalType: 'LOSE_WEIGHT', calorieGoal: 2000);
      const body = BodyLogEntry(
        id: 'b1',
        weightKg: 70,
        heightCm: 175,
        waistCm: 90,
        bmi: 0,
        rfm: 0,
        lbmKg: 0,
        bmr: 0,
        tdee: 0,
        ibwKg: 0,
      );
      DashboardPreloadCache.store(
        date: today,
        log: const {},
        waterMl: 0,
        settings: UserSettings.defaults,
        profile: profile,
        goals: goals,
        bodyEntry: body,
      );

      final bundle = DashboardPreloadCache.takeProfileBundle(today);
      expect(bundle, isNotNull);
      expect(bundle!.$1, same(profile));
      expect(bundle.$2, same(goals));
      expect(bundle.$3, same(body));

      expect(DashboardPreloadCache.takeProfileBundle(today), isNull,
          reason: 'bundle must not be servable twice');
    });

    test('clear() wipes every slot', () {
      final today = DateTime(2026, 1, 1);
      DashboardPreloadCache.store(
        date: today,
        log: const {'ok': true},
        waterMl: 500,
        settings: UserSettings.defaults,
        profile: _fakeProfile(),
      );
      DashboardPreloadCache.clear();
      expect(DashboardPreloadCache.takeLog(today), isNull);
      expect(DashboardPreloadCache.takeWater(today), isNull);
      expect(DashboardPreloadCache.takeSettings(), isNull);
      expect(DashboardPreloadCache.takeProfileBundle(today), isNull);
    });
  });
}
