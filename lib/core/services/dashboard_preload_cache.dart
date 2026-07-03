import '../../features/nutration/services/user_settings_service.dart' show UserSettings;
import '../../features/nutration/services/goals_service.dart' show UserGoals;
import '../../features/nutration/services/body_service.dart' show BodyLogEntry;
import '../../features/setup/models/profile_models.dart' show UserProfileData;

/// One-shot warm cache filled in by the startup splash screen while it runs
/// the session check, so HomeScreen's first load can reuse data that was
/// already fetched moments earlier instead of re-requesting it over the
/// network. Every `take*` getter consumes its slot, so it only ever serves
/// the first HomeScreen mount right after a cold launch — never stale data
/// on a later visit.
class DashboardPreloadCache {
  DashboardPreloadCache._();

  static DateTime? _date;
  static Map<String, dynamic>? _log;
  static int? _waterMl;
  static UserSettings? _settings;
  static UserProfileData? _profile;
  static UserGoals? _goals;
  static BodyLogEntry? _bodyEntry;

  static void clear() {
    _date = null;
    _log = null;
    _waterMl = null;
    _settings = null;
    _profile = null;
    _goals = null;
    _bodyEntry = null;
  }

  static bool _sameDay(DateTime d) {
    final date = _date;
    return date != null &&
        date.year == d.year &&
        date.month == d.month &&
        date.day == d.day;
  }

  static void store({
    required DateTime date,
    required Map<String, dynamic> log,
    required int waterMl,
    required UserSettings settings,
    required UserProfileData profile,
    UserGoals? goals,
    BodyLogEntry? bodyEntry,
  }) {
    _date = date;
    _log = log;
    _waterMl = waterMl;
    _settings = settings;
    _profile = profile;
    _goals = goals;
    _bodyEntry = bodyEntry;
  }

  static Map<String, dynamic>? takeLog(DateTime date) {
    if (!_sameDay(date)) return null;
    final v = _log;
    _log = null;
    return v;
  }

  static int? takeWater(DateTime date) {
    if (!_sameDay(date)) return null;
    final v = _waterMl;
    _waterMl = null;
    return v;
  }

  static UserSettings? takeSettings() {
    final v = _settings;
    _settings = null;
    return v;
  }

  /// Profile, goals, and body are only ever served together (mirroring
  /// `_loadProfileData`'s single `Future.wait`) so callers never have to
  /// reconcile a partially-cached result.
  static (UserProfileData, UserGoals?, BodyLogEntry?)? takeProfileBundle(
      DateTime date) {
    if (!_sameDay(date) || _profile == null) return null;
    final bundle = (_profile!, _goals, _bodyEntry);
    _profile = null;
    _goals = null;
    _bodyEntry = null;
    return bundle;
  }
}
