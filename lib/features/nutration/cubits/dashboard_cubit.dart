import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/services/dashboard_preload_cache.dart';
import '../../Log/models/food_item.dart';
import '../../Log/services/ingredient_service.dart';
import '../../Log/services/log_service.dart';
import '../../Log/services/meal_service.dart';
import '../../setup/service/profile_service.dart';
import '../models/nutrition_model.dart';
import '../services/body_service.dart';
import '../services/goals_service.dart';
import '../services/user_settings_service.dart';
import '../services/water_service.dart';
import 'dashboard_state.dart';

/// Owns every piece of data the dashboard screen shows: today's log, water,
/// settings, profile/goals/body, and streak stats. The screen itself keeps
/// only pure UI state (bottom-nav index, scan-menu open/close animation) —
/// everything that used to be a `setState`-backed instance field on
/// `_HomeScreenState` lives here instead, so other screens could eventually
/// subscribe to the same cubit instead of re-fetching.
class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit() : super(DashboardState(date: DateTime.now()));

  final _settingsService = UserSettingsService();
  final _goalsService = GoalsService();
  final _logService = LogService();
  final _mealService = MealService();
  final _waterService = WaterService();

  Timer? _weightDebounce;

  // Ingredient IDs currently mid-POST for each meal type, keyed separately
  // from FoodItem.logId (which is only set once the POST *response* comes
  // back). Without this, calling applyLocalMealItems/applyAddedFoodItems
  // twice for the same meal type before the first _syncLog's logIngredient
  // call resolves would log the same pending item a second time, since
  // logId == null wasn't enough on its own to tell "already saved" apart
  // from "already being saved".
  final Map<MealType, Set<String>> _pendingLogIds = {
    for (final t in MealType.values) t: <String>{},
  };

  /// Kicks off every initial load in parallel, same as the old initState.
  void init() {
    loadLog();
    loadWaterData();
    loadSettings();
    loadProfileData();
    computeStreak();
  }

  @override
  Future<void> close() {
    _weightDebounce?.cancel();
    return super.close();
  }

  double _goalTypeOffset(String goalType) {
    switch (goalType.toUpperCase()) {
      case 'LOSE_WEIGHT':
        return -400;
      case 'GAIN_MUSCLE':
      case 'GAIN_WEIGHT':
        return 400;
      default:
        return 0;
    }
  }

  Future<void> loadSettings() async {
    final settings = DashboardPreloadCache.takeSettings() ?? await _settingsService.getSettings();
    if (isClosed) return;
    emit(state.copyWith(userSettings: settings));
  }

  Future<void> loadWaterData() async {
    final waterMl = DashboardPreloadCache.takeWater(state.date) ??
        await _waterService.getWaterForDate(state.date);
    if (isClosed) return;
    emit(state.copyWith(waterMl: waterMl));
  }

  Future<void> loadProfileData() async {
    try {
      dynamic profile;
      UserGoals? goals;
      BodyLogEntry? bodyEntry;

      final cached = DashboardPreloadCache.takeProfileBundle(state.date);
      if (cached != null) {
        profile = cached.$1;
        goals = cached.$2;
        bodyEntry = cached.$3;
      } else {
        final results = await Future.wait([
          ProfileService().getMe(),
          _goalsService.getGoals(),
          BodyService().getBodyForDate(state.date),
        ]);
        profile = results[0] as dynamic;
        goals = results[1] as UserGoals?;
        bodyEntry = results[2] as BodyLogEntry?;
      }
      if (isClosed) return;

      // Prefer goals-API targets; fall back to tdee_estimate ± offset; then 2000
      int calGoal = goals?.calorieGoal ?? 0;
      double protGoal = goals?.proteinGoal ?? 0;
      double fatGoal = goals?.fatGoal ?? 0;
      double carbGoal = goals?.carbGoal ?? 0;

      if (calGoal == 0 && (goals?.tdeeEstimate ?? 0) > 0) {
        final offset = _goalTypeOffset(goals!.goalType);
        calGoal = (goals.tdeeEstimate! + offset).clamp(1200.0, 5000.0).round();
      }
      if (calGoal == 0 && bodyEntry != null && bodyEntry.tdee > 0) {
        final offset = _goalTypeOffset(goals?.goalType ?? 'MAINTAIN');
        calGoal = (bodyEntry.tdee + offset).clamp(1200.0, 5000.0).round();
      }
      if (calGoal == 0) calGoal = 2000;
      if (protGoal == 0) protGoal = calGoal * 0.30 / 4;
      if (fatGoal == 0) fatGoal = calGoal * 0.25 / 9;
      if (carbGoal == 0) carbGoal = calGoal * 0.45 / 4;

      emit(state.copyWith(
        // copyWith's `field ?? this.field` pattern can't represent "clear
        // this field" — passing null here would silently keep the old
        // avatar URL after the user removes their photo. clearProfileImage
        // is the explicit escape hatch (same pattern as clearSyncError).
        profileImageUrl: profile.imageUrl as String?,
        clearProfileImage: profile.imageUrl == null,
        userName: profile.name as String,
        weightKg: state.weightKg == 0 ? profile.weight as double : null,
        // Unlike weightKg/heightCm/waistCm (only ever seeded once, then
        // owned by today's body-log entry below), startWeightKg's source of
        // truth is always goals.startWeight — the backend resets it to the
        // user's current weight whenever target_weight actually changes
        // (a "new goal" baseline). Freezing it after first load meant that
        // reset was never picked up without a full app restart, so the
        // progress ring kept computing against a stale baseline.
        startWeightKg: goals?.startWeight ?? (profile.weight as double),
        heightCm: state.heightCm == 0 ? profile.height as double : null,
        waistCm: state.waistCm == 0 ? profile.waistCm as double : null,
        goalType: goals?.goalType,
        targetWeightKg: goals != null ? (goals.targetWeight ?? 0) : null,
        calGoal: calGoal,
        proteinGoal: protGoal,
        fatGoal: fatGoal,
        carbGoal: carbGoal,
      ));

      if (bodyEntry != null) {
        emit(state.copyWith(
          weightKg: bodyEntry.weightKg,
          heightCm: bodyEntry.heightCm,
          waistCm: bodyEntry.waistCm,
          bodyLogId: bodyEntry.id,
        ));
      }
    } catch (_) {
      if (!isClosed && state.calGoal == 0) {
        emit(state.copyWith(calGoal: 2000));
      }
    }
  }

  Future<void> computeStreak() async {
    try {
      final today = DateTime.now();
      final logs = await _logService.getLogs(
        startDate: today.subtract(const Duration(days: 60)),
        endDate: today,
        limit: 60,
      );
      String fmtDate(DateTime d) =>
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

      final loggedDates = <String>{};
      for (final log in logs) {
        final mealLogs = log['meal_logs'] ?? log['meals'];
        final ingLogs = log['ingredient_logs'] ?? log['ingredients'];
        final hasMeals = mealLogs is List && mealLogs.isNotEmpty;
        final hasIngredients = ingLogs is List && ingLogs.isNotEmpty;
        final totalCal = log['total_calories'] ?? log['calories'] ?? log['totalCalories'];
        final hasCalories = totalCal is num && totalCal > 0;
        final mealCount = log['meal_count'] ?? log['mealCount'];
        final ingCount = log['ingredient_count'] ?? log['ingredientCount'];
        final hasCounts = (mealCount is num && mealCount > 0) || (ingCount is num && ingCount > 0);
        final canVerify = mealLogs is List || ingLogs is List || totalCal != null || mealCount != null;
        if (canVerify && !hasMeals && !hasIngredients && !hasCalories && !hasCounts) continue;

        String? dateStr;
        for (final key in ['date', 'log_date', 'recorded_at', 'day']) {
          final v = log[key]?.toString();
          if (v != null && v.length >= 10) {
            dateStr = v.substring(0, 10);
            break;
          }
        }
        if (dateStr == null) {
          final raw = log['created_at']?.toString() ?? log['updatedAt']?.toString();
          if (raw != null) {
            try {
              dateStr = fmtDate(DateTime.parse(raw).toLocal());
            } catch (_) {}
          }
        }
        if (dateStr != null) loggedDates.add(dateStr);
      }

      int streak = 0;
      final todayStr = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
      var check = loggedDates.contains(todayStr) ? today : today.subtract(const Duration(days: 1));
      while (true) {
        final s = '${check.year}-${check.month.toString().padLeft(2, '0')}-${check.day.toString().padLeft(2, '0')}';
        if (loggedDates.contains(s)) {
          streak++;
          check = check.subtract(const Duration(days: 1));
        } else {
          break;
        }
      }

      final monday = today.subtract(Duration(days: today.weekday - 1));
      final weekLogged = <int>{};
      for (int i = 0; i < 7; i++) {
        final d = monday.add(Duration(days: i));
        final s = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
        if (loggedDates.contains(s)) weekLogged.add(i);
      }

      int best = 0, run = 0;
      for (int i = 60; i >= 0; i--) {
        final d = today.subtract(Duration(days: i));
        final s = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
        if (loggedDates.contains(s)) {
          run++;
          if (run > best) best = run;
        } else {
          run = 0;
        }
      }

      if (isClosed) return;
      emit(state.copyWith(
        streakDays: streak,
        loggedWeekDays: weekLogged,
        bestStreak: best,
        totalLoggedDays: loggedDates.length,
        consistencyRate: weekLogged.length / 7 * 100,
        allLoggedDates: loggedDates,
      ));
    } catch (_) {}
  }

  Future<void> loadBodyData() async {
    try {
      final entry = await BodyService().getBodyForDate(state.date);
      if (!isClosed && entry != null) {
        emit(state.copyWith(
          weightKg: entry.weightKg,
          heightCm: entry.heightCm,
          waistCm: entry.waistCm,
          bodyLogId: entry.id,
        ));
      }
    } catch (_) {}
  }

  /// Optimistically updates the weight locally, then persists after a
  /// debounce — same behavior as the old `_adjustWeight`, just with the
  /// Timer owned by the Cubit (cleaned up in `close()`) instead of the
  /// widget's `dispose()`.
  void adjustWeight(double delta, {required void Function() onMissingMeasurements}) {
    final newWeight = double.parse((state.weightKg + delta).toStringAsFixed(1));
    if (newWeight <= 0) return;
    emit(state.copyWith(weightKg: newWeight));
    _weightDebounce?.cancel();
    _weightDebounce = Timer(const Duration(milliseconds: 600), () async {
      if (isClosed) return;
      if (state.heightCm <= 0 || state.waistCm <= 0) {
        onMissingMeasurements();
        return;
      }
      try {
        final saved = await BodyService().saveBodyLog(
          state.date, state.weightKg, state.heightCm, state.waistCm,
          existingId: state.bodyLogId,
        );
        if (saved != null && !isClosed) emit(state.copyWith(bodyLogId: saved.id));
      } catch (_) {}
      // Do NOT reload body data here — it would overwrite the user's local
      // change with whatever the backend currently has.
    });
  }

  /// Flushes a pending debounced weight save immediately (used right before
  /// navigating away, so the value isn't lost if the debounce hasn't fired).
  Future<void> flushPendingWeightSave() async {
    if (_weightDebounce?.isActive != true) return;
    _weightDebounce!.cancel();
    if (state.heightCm > 0 && state.waistCm > 0) {
      final saved = await BodyService().saveBodyLog(
        state.date, state.weightKg, state.heightCm, state.waistCm,
        existingId: state.bodyLogId,
      );
      if (saved != null && !isClosed) emit(state.copyWith(bodyLogId: saved.id));
      await loadBodyData();
    }
  }

  Future<void> addCup() async {
    final added = state.userSettings.cupSizeMl;
    final before = state.waterMl;
    emit(state.copyWith(waterMl: before + added));
    final confirmedTotal = await _waterService.addWater(state.date, added);
    if (isClosed) return;
    if (confirmedTotal == null) {
      // The write failed — roll back the optimistic increment instead of
      // leaving the UI showing a total the server never recorded.
      emit(state.copyWith(
        waterMl: before,
        syncErrorMessage: 'Failed to log water — please try again.',
      ));
    } else if (confirmedTotal != state.waterMl) {
      // Reconcile to the server's actual total in case anything else
      // changed it concurrently.
      emit(state.copyWith(waterMl: confirmedTotal));
    }
  }

  void setWaterFromScreen(int waterMl, UserSettings settings) {
    emit(state.copyWith(waterMl: waterMl, userSettings: settings));
  }

  Future<int?> addWaterAmount(int amount) => _waterService.addWater(state.date, amount);

  Future<int?> removeWaterAmount(int amount) => _waterService.removeWater(state.date, amount);

  List<Map<String, dynamic>> _extractList(Map<String, dynamic> data, List<String> keys) {
    for (final k in keys) {
      final v = data[k];
      if (v is List) return v.cast<Map<String, dynamic>>();
    }
    return [];
  }

  MealType _parseMealType(String s) {
    switch (s.toUpperCase()) {
      case 'LUNCH':
        return MealType.lunch;
      case 'DINNER':
        return MealType.dinner;
      case 'SNACK':
      case 'SNACKS':
        return MealType.snacks;
      default:
        return MealType.breakfast;
    }
  }

  String mealTypeStr(MealType type) {
    switch (type) {
      case MealType.breakfast:
        return 'BREAKFAST';
      case MealType.lunch:
        return 'LUNCH';
      case MealType.dinner:
        return 'DINNER';
      case MealType.snacks:
        return 'SNACK';
    }
  }

  Future<void> loadLog() async {
    emit(state.copyWith(logLoading: true));
    try {
      final log = DashboardPreloadCache.takeLog(state.date) ?? await _logService.getLogByDate(state.date);

      final newMealItems = {
        MealType.breakfast: <FoodItem>[],
        MealType.lunch: <FoodItem>[],
        MealType.dinner: <FoodItem>[],
        MealType.snacks: <FoodItem>[],
      };

      final rawIng = log['ingredient_logs'] ?? log['ingredientLogs'] ?? log['log_ingredients'] ?? log['ingredients'] ?? log['history'];
      final rawIngredients = rawIng is List ? rawIng : <dynamic>[];

      for (final entry in rawIngredients) {
        final e = entry as Map<String, dynamic>;

        final rawIng = e['ingredient'];
        final ing = rawIng is Map ? Map<String, dynamic>.from(rawIng) : <String, dynamic>{};
        final logId = e['id']?.toString();
        final ingredientId = ing['id']?.toString() ?? e['ingredient_id']?.toString() ?? e['ingredientId']?.toString() ?? '';
        var name = (ing['name'] ?? e['name'] ?? '') as String;
        var kcal100 = (ing['calories_per_100g'] ?? ing['caloriesPer100g'] ?? e['calories_per_100g'] ?? 0).toDouble();
        var carb100 = (ing['carbs_per_100g'] ?? ing['carbsPer100g'] ?? e['carbs_per_100g'] ?? 0).toDouble();
        var protein100 = (ing['protein_per_100g'] ?? ing['proteinPer100g'] ?? e['protein_per_100g'] ?? 0).toDouble();
        var fat100 = (ing['fat_per_100g'] ?? ing['fatPer100g'] ?? e['fat_per_100g'] ?? 0).toDouble();
        final unit = (e['unit'] ?? 'g') as String;
        final quantity = (e['quantity'] ?? 100).toDouble();
        final mealType = _parseMealType((e['type'] ?? e['meal_type'] ?? e['mealType'] ?? 'BREAKFAST') as String);
        var portions = <Portion>[];

        // A unit like "pcs" can't be converted to grams without the
        // ingredient's portions, same as TodaysMealsScreen._loadData —
        // otherwise gramsFor() falls back to treating quantity as grams,
        // wildly undercounting anything not already in mass units.
        if ((name.isEmpty || !massUnitToGrams.containsKey(unit)) && ingredientId.isNotEmpty) {
          try {
            final fetched = await IngredientService().getIngredientById(ingredientId);
            name = fetched.name;
            kcal100 = fetched.kcalPer100;
            carb100 = fetched.carbsPer100;
            protein100 = fetched.proteinPer100;
            fat100 = fetched.fatPer100;
            portions = fetched.portions;
          } catch (_) {}
        }

        newMealItems[mealType]!.add(FoodItem(
          id: ingredientId,
          name: name,
          kcalPer100: kcal100,
          carbsPer100: carb100,
          proteinPer100: protein100,
          fatPer100: fat100,
          unit: unit,
          quantity: quantity,
          portions: portions,
          isAdded: true,
          logId: logId,
        ));
      }

      final newMealLogs = {
        MealType.breakfast: <LoggedMeal>[],
        MealType.lunch: <LoggedMeal>[],
        MealType.dinner: <LoggedMeal>[],
        MealType.snacks: <LoggedMeal>[],
      };
      final allMealLogs = _extractList(log, ['meal_logs', 'meals']);
      final seenMealLogIds = <String>{};
      for (final e in allMealLogs) {
        final id = e['id']?.toString() ?? '';
        if (id.isNotEmpty && !seenMealLogIds.add(id)) continue;
        final meal = e['meal'] as Map<String, dynamic>? ?? {};
        final mealType = _parseMealType((e['type'] ?? e['meal_type'] ?? e['mealType'] ?? 'BREAKFAST') as String);
        final mealId = meal['id']?.toString() ?? e['meal_id']?.toString() ?? '';
        String name = (meal['name'] ?? e['name'] ?? '') as String;
        double baseCalories = (meal['total_calories'] ?? meal['totalCalories'] ?? e['total_calories'] ?? e['calories'] ?? 0).toDouble();
        double baseProtein = (meal['protein_grams'] ?? meal['proteinGrams'] ?? e['protein_grams'] ?? 0).toDouble();
        double baseCarbs = (meal['carb_grams'] ?? meal['carbGrams'] ?? e['carb_grams'] ?? 0).toDouble();
        double baseFat = (meal['fat_grams'] ?? meal['fatGrams'] ?? e['fat_grams'] ?? 0).toDouble();

        final computedKcal = baseProtein * 4 + baseCarbs * 4 + baseFat * 9;
        if (computedKcal == 0 && baseCalories == 0 && mealId.isNotEmpty) {
          try {
            final fullMeal = await _mealService.getMealById(mealId);
            if (name.isEmpty) name = fullMeal.name;
            baseProtein = fullMeal.proteinGrams;
            baseCarbs = fullMeal.carbGrams;
            baseFat = fullMeal.fatGrams;
            baseCalories = fullMeal.totalCalories;
          } catch (_) {}
        }

        newMealLogs[mealType]!.add(LoggedMeal(
          logId: id,
          mealId: mealId,
          name: name,
          baseCalories: baseCalories,
          baseProtein: baseProtein,
          baseCarbs: baseCarbs,
          baseFat: baseFat,
          mealType: (e['type'] ?? e['meal_type'] ?? e['mealType'] ?? 'BREAKFAST') as String,
          portionMultiplier: (e['portion_multiplier'] ?? e['portionMultiplier'] ?? 1.0).toDouble(),
        ));
      }

      if (isClosed) return;
      emit(state.copyWith(mealItems: newMealItems, mealLogs: newMealLogs));
    } catch (_) {
    } finally {
      if (!isClosed) emit(state.copyWith(logLoading: false));
    }
  }

  /// Applies a locally-edited meal-type item list to state immediately (so
  /// the UI updates without waiting on the network), then fires the
  /// add/delete calls to the backend in the background.
  void applyLocalMealItems(MealType type, List<FoodItem> newItems) {
    final oldItems = List<FoodItem>.from(state.mealItems[type]!);
    final updated = Map<MealType, List<FoodItem>>.from(state.mealItems);
    updated[type] = newItems;
    emit(state.copyWith(mealItems: updated));
    _syncLog(type, oldItems, newItems);
  }

  Future<void> _syncLog(MealType type, List<FoodItem> oldItems, List<FoodItem> newItems) async {
    final pending = _pendingLogIds[type]!;
    final oldIngredientIds = oldItems.where((i) => i.logId != null).map((i) => i.id).toSet();
    final toLog = newItems
        .where((i) => i.logId == null && !oldIngredientIds.contains(i.id) && !pending.contains(i.id))
        .toList();

    for (final item in toLog) {
      pending.add(item.id);
      try {
        final result = await _logService.logIngredient(
          date: state.date,
          ingredientId: item.id,
          quantity: item.quantity,
          unit: item.unit,
          mealType: mealTypeStr(type),
        );
        item.logId = result['id']?.toString();
      } catch (e) {
        if (!isClosed) {
          emit(state.copyWith(
            syncErrorMessage: 'Failed to save ${item.name}: ${e.toString().replaceAll('Exception: ', '')}',
          ));
        }
      } finally {
        pending.remove(item.id);
      }
    }

    final newIds = newItems.map((i) => i.id).toSet();
    for (final old in oldItems) {
      if (!newIds.contains(old.id) && old.logId != null) {
        try {
          await _logService.deleteLoggedIngredient(
            date: state.date,
            logIngredientId: old.logId!,
          );
        } catch (_) {}
      }
    }

    computeStreak();
  }

  /// Called when the "add food" screen returns items grouped by meal type —
  /// mirrors the old `onDone` callback's grouping/sync logic.
  void applyAddedFoodItems(MealType openedType, List<FoodItem> oldItemsForOpenedType, Map<MealType, List<FoodItem>> grouped) {
    final updated = Map<MealType, List<FoodItem>>.from(state.mealItems);
    for (final entry in grouped.entries) {
      updated[entry.key] = entry.value;
    }
    emit(state.copyWith(mealItems: updated));

    for (final entry in grouped.entries) {
      final t = entry.key;
      _syncLog(t, t == openedType ? oldItemsForOpenedType : const [], entry.value);
    }
  }

  void clearSyncError() {
    emit(state.copyWith(clearSyncError: true));
  }

  void goToDay(DateTime day) {
    emit(state.copyWith(date: day));
    loadLog();
    loadWaterData();
    loadBodyData();
  }

  Future<void> refreshAll() async {
    await Future.wait([loadLog(), loadWaterData(), loadProfileData(), computeStreak()]);
  }
}
