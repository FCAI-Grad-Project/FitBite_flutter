import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'profile_state.dart';
import '../service/profile_service.dart';
import '../models/profile_models.dart';
import '../../nutration/services/body_service.dart';
import '../../../core/utils/app_logger.dart';

class ProfileCubit extends Cubit<ProfileState> {
  final AllergyService _allergyService;
  final ProfileService _profileService;
  final AvatarService _avatarService;

  ProfileCubit({
    required AllergyService allergyService,
    required ProfileService profileService,
    required AvatarService avatarService,
  })  : _allergyService = allergyService,
        _profileService = profileService,
        _avatarService = avatarService,
        super(const ProfileInitial());

  // Stored data
  String? _username;
  DateTime? _dob;
  String? _gender;
  File? _avatarFile;
  String? _timeZone;
  String? _country;
  String? _goal;
  double? _height;
  double? _weight;
  int? _activityLevel;
  double? _waistline;
  double? _targetWeight;
  List<String> _allergyIds = [];
  String? _diet;
  String? _cookingSkill;
  String? _progressPace;

  // Getters
  String get username => _username ?? '';
  String get gender => _gender ?? '';
  String get goal => _goal ?? '';
  String get country => _country ?? 'Not selected';
  String get timeZone => _timeZone ?? 'UTC';
  String get heightWithUnit => _height != null ? '${_height!.toInt()} cm' : '';
  String get weightWithUnit => _weight != null ? '${_weight!.toInt()} kg' : '';
  String get waistlineWithUnit => _waistline != null ? '${_waistline!.toInt()} cm' : '';
  String get targetWeightWithUnit => _targetWeight != null ? '${_targetWeight!.toInt()} kg' : '';
  String get diet => _diet ?? '';
  String get cookingSkill => _cookingSkill ?? '';
  String get progressPace => _progressPace ?? 'Balanced';

  String get formattedDateOfBirth {
    if (_dob == null) return '';
    return '${_dob!.year}-${_dob!.month.toString().padLeft(2, '0')}-${_dob!.day.toString().padLeft(2, '0')}';
  }

  // Display-only — the review screen's human-readable label. This is
  // independent of _parseActivityLevel() below, which is what actually
  // gets sent to the backend, so reformatting this can't affect the
  // submitted value.
  String get activityLevelName {
    switch (_activityLevel) {
      case 0: return 'Sedentary';
      case 1: return 'Lightly Active';
      case 2: return 'Moderately Active';
      case 3: return 'Very Active';
      case 4: return 'Extra Active';
      default: return 'Moderately Active';
    }
  }

  String getAllergiesNames() {
    return _allergyIds
        .map((id) => AllergyService.getAllergyNameById(id))
        .join(', ');
  }

  void saveStep1Data({
    required String username,
    required DateTime dob,
    required String gender,
    File? avatarFile,
    required String timeZone,
    required String country,
  }) {
    _username = username;
    _dob = dob;
    _gender = gender;
    _avatarFile = avatarFile;
    _timeZone = timeZone;
    _country = country;
    AppLogger.d('💾 Step 1 saved - Username: $username, Avatar: ${avatarFile?.path ?? 'No image selected'}');
    emit(Step1DataSaved(
      username: username,
      dob: dob,
      gender: gender,
      avatarUrl: null,
      timeZone: timeZone,
    ));
  }

  void saveStep2Data({required String goal}) {
    _goal = goal;
    emit(Step2DataSaved(goal: goal));
  }

  void saveStep3Data({
    required double height,
    required double weight,
    required int activityLevel,
  }) {
    _height = height;
    _weight = weight;
    _activityLevel = activityLevel;
    emit(Step3DataSaved(
      height: height,
      weight: weight,
      activityLevel: activityLevel,
    ));
  }

  void saveStep4Data({
    required double waistline,
    required double targetWeight,
    required List<String> allergyIds, // ✅ IDs مش أسماء
  }) {
    _waistline = waistline;
    _targetWeight = targetWeight;
    _allergyIds = allergyIds; // ✅ IDs مش أسماء
    emit(Step4DataSaved(
      waistline: waistline,
      targetWeight: targetWeight,
      allergyIds: allergyIds,
    ));
  }

  void saveStep5Data({
    required String diet,
    required String cookingSkill,
    required String progressPace,
  }) {
    _diet = diet;
    _cookingSkill = cookingSkill;
    _progressPace = progressPace;
    emit(Step5DataSaved(
      diet: diet,
      cookingSkill: cookingSkill,
      progressPace: progressPace,
    ));
  }

  Future<void> submitProfile(BuildContext context) async {
    if (_username == null ||
        _dob == null ||
        _gender == null ||
        _timeZone == null ||
        _goal == null ||
        _height == null ||
        _weight == null ||
        _activityLevel == null ||
        _waistline == null ||
        _targetWeight == null ||
        _diet == null ||
        _cookingSkill == null ||
        _progressPace == null) {
      emit(const ProfileSetupError('Please complete all steps first'));
      return;
    }

    emit(const ProfileSubmitting());

    try {
      // 1. الحساسيات أولاً
      for (String allergyId in _allergyIds) {
        try {
          await _allergyService.addAllergy(allergyId, 'MEDIUM');
        } catch (e) {
          emit(ProfileSetupError(
              'Failed to save allergy: ${AllergyService.getAllergyNameById(allergyId)}'));
          return;
        }
      }

      // 2. إرسال الـ profile
      final profileDto = ProfileSetupDto(
        name: _username!,
        gender: _parseGender(_gender!),
        dateOfBirth: formattedDateOfBirth,
        height: _height!,
        weight: _weight!,
        waistCm: _waistline,
        activityLevel: _parseActivityLevel(_activityLevel!),
        progressPace: _parseProgressPace(_progressPace!),
        cookingSkill: _parseCookingSkill(_cookingSkill!),
        bodyType: null,
        timeZone: _timeZone!,
        goalType: _parseGoal(_goal!),
        dietaryType: _parseDiet(_diet!),
        targetWeight: _targetWeight,
      );

      try {
        await _profileService.setupProfile(profileDto);
      } catch (e) {
        final msg = e.toString();
        // 500 FK violation means the user_id from the token doesn't exist in DB
        // (happens after a DB reset with a stale stored token)
        if (msg.contains('P2003') || msg.contains('foreign key') || msg.contains('500')) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove('access_token');
          await prefs.remove('refresh_token');
          emit(const ProfileSetupError('Session expired. Please log in again.'));
          return;
        }
        rethrow;
      }
      AppLogger.d('✅ Profile setup complete!');

      // Save initial body log so the start weight appears as the first chart point
      try {
        final today = DateTime.now();
        await BodyService().saveBodyLog(
          DateTime(today.year, today.month, today.day),
          _weight!,
          _height!,
          _waistline!,
        );
      } catch (e) {
        AppLogger.d('⚠️ Could not save initial body log: $e');
      }

      // 3. رفع الصورة بعد الـ profile
      if (_avatarFile != null) {
        AppLogger.d('📤 Starting avatar upload...');
        try {
          final url = await _avatarService.uploadAvatar(_avatarFile!);
          AppLogger.d('✅ Avatar uploaded successfully! URL: $url');
        } catch (e) {
          AppLogger.d('❌ Avatar upload failed: $e');
        }
      } else {
        AppLogger.d('⚠️ No avatar selected, skipping upload');
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('profile_completed', true);

      emit(const ProfileSetupSuccess('Profile created successfully!'));
    } catch (e) {
      emit(ProfileSetupError(e.toString()));
    }
  }

  // Helper methods
  Gender _parseGender(String gender) {
    switch (gender) {
      case 'Male': return Gender.MALE;
      case 'Female': return Gender.FEMALE;
      default: return Gender.OTHER;
    }
  }

  ActivityLevel _parseActivityLevel(int level) {
    switch (level) {
      case 0: return ActivityLevel.SEDENTARY;
      case 1: return ActivityLevel.LIGHTLY_ACTIVE;
      case 2: return ActivityLevel.MODERATELY_ACTIVE;
      case 3: return ActivityLevel.VERY_ACTIVE;
      case 4: return ActivityLevel.EXTRA_ACTIVE;
      default: return ActivityLevel.MODERATELY_ACTIVE;
    }
  }

  ProgressPace _parseProgressPace(String pace) {
    switch (pace) {
      case 'Relaxed': return ProgressPace.RELAXED;
      case 'Balanced': return ProgressPace.BALANCED;
      case 'Aggressive': return ProgressPace.AGGRESSIVE;
      default: return ProgressPace.BALANCED;
    }
  }

  CookingSkill _parseCookingSkill(String skill) {
    switch (skill) {
      case 'Beginner': return CookingSkill.BEGINNER;
      case 'Intermediate': return CookingSkill.INTERMEDIATE;
      case 'Advanced': return CookingSkill.ADVANCED;
      default: return CookingSkill.INTERMEDIATE;
    }
  }

  GoalType _parseGoal(String goal) {
    switch (goal) {
      case 'Lose Weight': return GoalType.LOSE_WEIGHT;
      case 'Build Muscle': return GoalType.GAIN_MUSCLE;
      case 'Maintain Weight': return GoalType.MAINTAIN;
      case 'Improve Health': return GoalType.MAINTAIN;
      default: return GoalType.MAINTAIN;
    }
  }

  DietaryType _parseDiet(String diet) {
    switch (diet) {
      case 'Mediterranean': return DietaryType.MEDITERRANEAN;
      case 'Balanced': return DietaryType.BALANCED;
      case 'Vegan': return DietaryType.VEGAN;
      case 'Pescatarian': return DietaryType.PESCATARIAN;
      case 'Keto': return DietaryType.KETO;
      default: return DietaryType.BALANCED;
    }
  }
}