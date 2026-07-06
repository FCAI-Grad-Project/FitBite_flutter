import '../../Log/models/food_item.dart';
import '../models/nutrition_model.dart';
import '../services/user_settings_service.dart';

/// A logged meal (as opposed to a logged raw ingredient) — mirrors what the
/// backend's meal_logs endpoint returns for a given day.
class LoggedMeal {
  final String logId;
  final String mealId;
  final String name;
  final double baseCalories;
  final double baseProtein;
  final double baseCarbs;
  final double baseFat;
  final String mealType;
  double portionMultiplier;

  LoggedMeal({
    required this.logId,
    required this.mealId,
    required this.name,
    required this.baseCalories,
    required this.baseProtein,
    required this.baseCarbs,
    required this.baseFat,
    required this.mealType,
    required this.portionMultiplier,
  });

  double get kcal {
    final fromMacros = (baseProtein * 4 + baseCarbs * 4 + baseFat * 9) * portionMultiplier;
    return fromMacros > 0 ? fromMacros : baseCalories * portionMultiplier;
  }

  double get protein => baseProtein * portionMultiplier;
  double get carb => baseCarbs * portionMultiplier;
  double get fat => baseFat * portionMultiplier;
}

Map<MealType, List<T>> _emptyMealMap<T>() => {
      MealType.breakfast: <T>[],
      MealType.lunch: <T>[],
      MealType.dinner: <T>[],
      MealType.snacks: <T>[],
    };

/// All dashboard data that used to live as loose instance fields on
/// `_HomeScreenState`. Pure UI-only concerns (bottom-nav index, scan-menu
/// open/close animation) stay in the widget — they don't belong here.
class DashboardState {
  final DateTime date;
  final bool logLoading;

  final int waterMl;
  final UserSettings userSettings;

  final double weightKg;
  final double heightCm;
  final double waistCm;
  final String? bodyLogId;
  final double startWeightKg;
  final double targetWeightKg;
  final String goalType;

  final int streakDays;
  final Set<int> loggedWeekDays;
  final int bestStreak;
  final int totalLoggedDays;
  final double consistencyRate;
  final Set<String> allLoggedDates;

  final String? profileImageUrl;
  final String userName;

  final int calGoal;
  final double proteinGoal;
  final double fatGoal;
  final double carbGoal;

  final Map<MealType, List<FoodItem>> mealItems;
  final Map<MealType, List<LoggedMeal>> mealLogs;

  /// One-shot message for the UI to show as a SnackBar and then clear via
  /// `DashboardCubit.clearSyncError()` — the standard Cubit pattern for
  /// side-effects that shouldn't re-fire on every rebuild.
  final String? syncErrorMessage;

  DashboardState({
    required this.date,
    this.logLoading = false,
    this.waterMl = 0,
    UserSettings? userSettings,
    this.weightKg = 0,
    this.heightCm = 0,
    this.waistCm = 0,
    this.bodyLogId,
    this.startWeightKg = 0,
    this.targetWeightKg = 0,
    this.goalType = 'MAINTAIN',
    this.streakDays = 0,
    this.loggedWeekDays = const {},
    this.bestStreak = 0,
    this.totalLoggedDays = 0,
    this.consistencyRate = 0.0,
    this.allLoggedDates = const {},
    this.profileImageUrl,
    this.userName = '',
    this.calGoal = 0,
    this.proteinGoal = 0,
    this.fatGoal = 0,
    this.carbGoal = 0,
    Map<MealType, List<FoodItem>>? mealItems,
    Map<MealType, List<LoggedMeal>>? mealLogs,
    this.syncErrorMessage,
  })  : userSettings = userSettings ?? UserSettings.defaults,
        mealItems = mealItems ?? _emptyMealMap<FoodItem>(),
        mealLogs = mealLogs ?? _emptyMealMap<LoggedMeal>();

  List<FoodItem> get allItems => mealItems.values.expand((l) => l).toList();

  // scaledKcal/scaledProtein/etc. treat their argument as grams — quantity
  // alone is only correct when unit == 'g'. Every logged item must go
  // through gramsFor(quantity, unit) first, same as logFood.dart and
  // food_details_sheet.dart already do.
  int get totalCal {
    final ingredientCal = allItems.fold(
        0, (s, f) => s + f.scaledKcal(f.gramsFor(f.quantity, f.unit) ?? f.quantity).toInt());
    final mealCal = mealLogs.values.expand((l) => l).fold(0.0, (s, m) => s + m.kcal);
    return ingredientCal + mealCal.toInt();
  }

  double get totalProtein =>
      allItems.fold(0.0, (s, f) => s + f.scaledProtein(f.gramsFor(f.quantity, f.unit) ?? f.quantity)) +
      mealLogs.values.expand((l) => l).fold(0.0, (s, m) => s + m.protein);
  double get totalFat =>
      allItems.fold(0.0, (s, f) => s + f.scaledFat(f.gramsFor(f.quantity, f.unit) ?? f.quantity)) +
      mealLogs.values.expand((l) => l).fold(0.0, (s, m) => s + m.fat);
  double get totalCarb =>
      allItems.fold(0.0, (s, f) => s + f.scaledCarbs(f.gramsFor(f.quantity, f.unit) ?? f.quantity)) +
      mealLogs.values.expand((l) => l).fold(0.0, (s, m) => s + m.carb);

  DashboardState copyWith({
    DateTime? date,
    bool? logLoading,
    int? waterMl,
    UserSettings? userSettings,
    double? weightKg,
    double? heightCm,
    double? waistCm,
    String? bodyLogId,
    double? startWeightKg,
    double? targetWeightKg,
    String? goalType,
    int? streakDays,
    Set<int>? loggedWeekDays,
    int? bestStreak,
    int? totalLoggedDays,
    double? consistencyRate,
    Set<String>? allLoggedDates,
    String? profileImageUrl,
    String? userName,
    int? calGoal,
    double? proteinGoal,
    double? fatGoal,
    double? carbGoal,
    Map<MealType, List<FoodItem>>? mealItems,
    Map<MealType, List<LoggedMeal>>? mealLogs,
    String? syncErrorMessage,
    bool clearSyncError = false,
    bool clearProfileImage = false,
  }) {
    return DashboardState(
      date: date ?? this.date,
      logLoading: logLoading ?? this.logLoading,
      waterMl: waterMl ?? this.waterMl,
      userSettings: userSettings ?? this.userSettings,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      waistCm: waistCm ?? this.waistCm,
      bodyLogId: bodyLogId ?? this.bodyLogId,
      startWeightKg: startWeightKg ?? this.startWeightKg,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      goalType: goalType ?? this.goalType,
      streakDays: streakDays ?? this.streakDays,
      loggedWeekDays: loggedWeekDays ?? this.loggedWeekDays,
      bestStreak: bestStreak ?? this.bestStreak,
      totalLoggedDays: totalLoggedDays ?? this.totalLoggedDays,
      consistencyRate: consistencyRate ?? this.consistencyRate,
      allLoggedDates: allLoggedDates ?? this.allLoggedDates,
      profileImageUrl: clearProfileImage ? null : (profileImageUrl ?? this.profileImageUrl),
      userName: userName ?? this.userName,
      calGoal: calGoal ?? this.calGoal,
      proteinGoal: proteinGoal ?? this.proteinGoal,
      fatGoal: fatGoal ?? this.fatGoal,
      carbGoal: carbGoal ?? this.carbGoal,
      mealItems: mealItems ?? this.mealItems,
      mealLogs: mealLogs ?? this.mealLogs,
      syncErrorMessage: clearSyncError ? null : (syncErrorMessage ?? this.syncErrorMessage),
    );
  }
}
