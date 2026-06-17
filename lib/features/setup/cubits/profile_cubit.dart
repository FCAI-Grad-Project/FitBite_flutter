// lib/features/setup/cubits/profile_cubit.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'profile_state.dart';
import '../service/profile_service.dart';
import '../models/profile_models.dart';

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
  String? _avatarUrl;
  String? _goal;
  double? _height;
  double? _weight;
  int? _activityLevel;
  double? _waistline;
  double? _targetWeight;
  List<String> _allergyIds = [];
  String? _diet;
  String? _cookingSkill;

  // Getters
  String get username => _username ?? '';
  String get gender => _gender ?? '';
  String get goal => _goal ?? '';
  String get heightWithUnit => _height != null ? '${_height!.toInt()} cm' : '';
  String get weightWithUnit => _weight != null ? '${_weight!.toInt()} kg' : '';
  String get waistlineWithUnit => _waistline != null ? '${_waistline!.toInt()} cm' : '';
  String get targetWeightWithUnit => _targetWeight != null ? '${_targetWeight!.toInt()} kg' : '';
  String get diet => _diet ?? '';
  String get cookingSkill => _cookingSkill ?? '';

  String get formattedDateOfBirth {
    if (_dob == null) return '';
    return '${_dob!.year}-${_dob!.month.toString().padLeft(2, '0')}-${_dob!.day.toString().padLeft(2, '0')}';
  }

  String get activityLevelName {
    switch (_activityLevel) {
      case 0: return 'SEDENTARY';
      case 1: return 'LIGHTLY_ACTIVE';
      case 2: return 'MODERATELY_ACTIVE';
      case 3: return 'VERY_ACTIVE';
      case 4: return 'ATHLETE';
      default: return 'MODERATELY_ACTIVE';
    }
  }

  String getAllergiesNames() {
    return _allergyIds
        .map((id) => AllergyService.getAllergyNameById(id))
        .join(', ');
  }

  // Save step data
  void saveStep1Data({
    required String username,
    required DateTime dob,
    required String gender,
    String? avatarUrl,
  }) {
    _username = username;
    _dob = dob;
    _gender = gender;
    _avatarUrl = avatarUrl;
    emit(Step1DataSaved(
      username: username,
      dob: dob,
      gender: gender,
      avatarUrl: avatarUrl,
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
    required List<String> allergyIds,
  }) {
    _waistline = waistline;
    _targetWeight = targetWeight;
    _allergyIds = allergyIds;
    emit(Step4DataSaved(
      waistline: waistline,
      targetWeight: targetWeight,
      allergyIds: allergyIds,
    ));
  }

  void saveStep5Data({
    required String diet,
    required String cookingSkill,
  }) {
    _diet = diet;
    _cookingSkill = cookingSkill;
    emit(Step5DataSaved(
      diet: diet,
      cookingSkill: cookingSkill,
    ));
  }

  // Submit all data
  Future<void> submitProfile(BuildContext context) async {
    if (_username == null ||
        _dob == null ||
        _gender == null ||
        _goal == null ||
        _height == null ||
        _weight == null ||
        _activityLevel == null ||
        _waistline == null ||
        _targetWeight == null ||
        _diet == null ||
        _cookingSkill == null) {
      emit(const ProfileSetupError('Please complete all steps first'));
      return;
    }

    emit(const ProfileSubmitting());

    try {
      // ✅ 1. الحساسيات الأول
      for (String allergyId in _allergyIds) {
        try {
          await _allergyService.addAllergy(allergyId, 'MEDIUM');
          print('✅ Allergy added: ${AllergyService.getAllergyNameById(allergyId)}');
        } catch (e) {
          print('❌ Allergy failed: ${AllergyService.getAllergyNameById(allergyId)} - $e');
          emit(AllergyAddError(
            allergyName: AllergyService.getAllergyNameById(allergyId),
            error: e.toString(),
          ));
          emit(ProfileSetupError('Failed to save allergy: ${AllergyService.getAllergyNameById(allergyId)}'));
          return;
        }
      }

      // ✅ 2. البروفايل بعد ما الحساسيات نجحت
      final profileDto = ProfileSetupDto(
        name: _username!,
        gender: _parseGender(_gender!),
        dateOfBirth: formattedDateOfBirth,
        height: _height!,
        weight: _weight!,
        waistCm: _waistline,
        activityLevel: _parseActivityLevel(_activityLevel!),
        progressPace: ProgressPace.BALANCED,
        cookingSkill: _parseCookingSkill(_cookingSkill!),
        bodyType: null,
        timeZone: 'Africa/Cairo',
        goalType: _parseGoal(_goal!),
        dietaryType: _parseDiet(_diet!),
        targetWeight: _targetWeight,
      );

      print('📤 Sending Profile Data: ${profileDto.toJson()}');
      await _profileService.setupProfile(profileDto);

      // ✅ 3. الاتنين نجحوا → حفظ profile_completed = true
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('profile_completed', true);
      print('========== ✅ تم حفظ profile_completed = true ✅ ==========');

      emit(const ProfileSetupSuccess('Profile created successfully!'));

    } catch (e) {
      print('========== ❌ خطأ في حفظ البروفايل: $e ❌ ==========');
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
      case 4: return ActivityLevel.ATHLETE;
      default: return ActivityLevel.MODERATELY_ACTIVE;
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