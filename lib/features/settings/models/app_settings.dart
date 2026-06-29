class AppSettings {
  final bool notificationsEnabled;
  final bool mealRemindersEnabled;
  final String breakfastTime;
  final String lunchTime;
  final String dinnerTime;
  final bool waterReminderEnabled;

  const AppSettings({
    required this.notificationsEnabled,
    required this.mealRemindersEnabled,
    required this.breakfastTime,
    required this.lunchTime,
    required this.dinnerTime,
    required this.waterReminderEnabled,
  });

  static AppSettings get defaults => const AppSettings(
        notificationsEnabled: false,
        mealRemindersEnabled: false,
        breakfastTime: '08:00',
        lunchTime: '13:00',
        dinnerTime: '19:00',
        waterReminderEnabled: false,
      );

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        notificationsEnabled: j['notifications_enabled'] as bool? ?? false,
        mealRemindersEnabled: j['meal_reminders_enabled'] as bool? ?? false,
        breakfastTime: j['breakfast_time'] as String? ?? '08:00',
        lunchTime: j['lunch_time'] as String? ?? '13:00',
        dinnerTime: j['dinner_time'] as String? ?? '19:00',
        waterReminderEnabled: j['water_reminder_enabled'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'notifications_enabled': notificationsEnabled,
        'meal_reminders_enabled': mealRemindersEnabled,
        'breakfast_time': breakfastTime,
        'lunch_time': lunchTime,
        'dinner_time': dinnerTime,
        'water_reminder_enabled': waterReminderEnabled,
      };

  AppSettings copyWith({
    bool? notificationsEnabled,
    bool? mealRemindersEnabled,
    String? breakfastTime,
    String? lunchTime,
    String? dinnerTime,
    bool? waterReminderEnabled,
  }) =>
      AppSettings(
        notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
        mealRemindersEnabled: mealRemindersEnabled ?? this.mealRemindersEnabled,
        breakfastTime: breakfastTime ?? this.breakfastTime,
        lunchTime: lunchTime ?? this.lunchTime,
        dinnerTime: dinnerTime ?? this.dinnerTime,
        waterReminderEnabled: waterReminderEnabled ?? this.waterReminderEnabled,
      );
}
