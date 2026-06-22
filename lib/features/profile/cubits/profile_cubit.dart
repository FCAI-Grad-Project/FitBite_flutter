// lib/features/profile/cubit/profile_cubit.dart

import 'dart:io';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import '../models/profile_model.dart';

import '../services/profile_service.dart';


part 'profile_state.dart';



class ProfileCubit2 extends Cubit<ProfileState> {
  final ProfileService2 _profileService;
  final GoalService2 _goalService;
  final AvatarService2 _avatarService;

  ProfileLoaded? _lastLoaded;

  ProfileCubit2({
    required ProfileService2 profileService,
    required GoalService2 goalService,
    required AvatarService2 avatarService,
  })  : _profileService = profileService,
        _goalService = goalService,
        _avatarService = avatarService,
        super(ProfileInitial());

  // ========== 📥 جلب البروفايل ==========
  Future<void> loadProfile() async {
    print('🔄 [DEBUG] loadProfile() called');
    emit(ProfileLoading());
    try {
      final profile = await _profileService.getProfile();
      final goals = await _goalService.getGoals();

      print('✅ [DEBUG] Profile loaded: ${profile.profile.name}');
      print('✅ [DEBUG] Goals loaded: ${goals.goalType}');

      final loadedState = ProfileLoaded(
        userProfile: profile,
        goals: goals,
        avatarUrl: profile.profile.imageUrl,
      );

      _lastLoaded = loadedState;
      emit(loadedState);
    } catch (e) {
      print('❌ [DEBUG] loadProfile error: $e');
      emit(ProfileError(message: e.toString()));
    }
  }

  // ========== 📤 تحديث البروفايل ==========
  Future<void> updateProfile(ProfileData2 profileData) async {
    print('🔄 [DEBUG] updateProfile() called');

    // ✅ نجيب userId من _lastLoaded أولاً
    String? userId = _lastLoaded?.userProfile.id;

    if (userId == null || userId.isEmpty) {
      final currentState = state;
      if (currentState is ProfileLoaded) {
        userId = currentState.userProfile.id;
      }
    }

    if (userId == null || userId.isEmpty) {
      print('❌ [DEBUG] User ID is null or empty!');
      throw Exception('User ID not found');
    }

    print('🆔 [DEBUG] User ID: $userId');

    emit(ProfileLoading());
    try {
      await _profileService.updateProfile(profileData, userId);

      final profile = await _profileService.getProfile();
      final goals = await _goalService.getGoals();

      print('✅ [DEBUG] Profile updated successfully!');

      final loadedState = ProfileLoaded(
        userProfile: profile,
        goals: goals,
        avatarUrl: profile.profile.imageUrl,
      );

      _lastLoaded = loadedState;
      emit(loadedState);
      emit(ProfileUpdateSuccess(message: 'Profile updated successfully!'));
    } catch (e) {
      print('❌ [DEBUG] updateProfile error: $e');
      emit(ProfileError(message: e.toString()));

      if (_lastLoaded != null) {
        emit(_lastLoaded!);
      }
      rethrow;
    }
  }

  // ========== 📸 رفع الصورة ==========
  Future<void> uploadAvatar(File imageFile) async {
    print('🔄 [DEBUG] uploadAvatar() called');
    emit(ProfileLoading());
    try {
      final imageUrl = await _avatarService.uploadAvatar(imageFile);

      final profile = await _profileService.getProfile();
      final goals = await _goalService.getGoals();

      print('✅ [DEBUG] Avatar uploaded successfully!');

      final loadedState = ProfileLoaded(
        userProfile: profile,
        goals: goals,
        avatarUrl: imageUrl,
      );

      _lastLoaded = loadedState;
      emit(loadedState);
      emit(AvatarUploadSuccess(imageUrl: imageUrl));
    } catch (e) {
      print('❌ [DEBUG] uploadAvatar error: $e');
      emit(ProfileError(message: e.toString()));

      if (_lastLoaded != null) {
        emit(_lastLoaded!);
      }
      rethrow;
    }
  }

  // ========== 📤 تحديث الأهداف (مصلح) ==========
  Future<void> updateGoals(UserGoals2 goals) async {
    print('🔄 [DEBUG] updateGoals() called');

    // ✅ نجيب userId من _lastLoaded أولاً
    String? userId = _lastLoaded?.userProfile.id;

    if (userId == null || userId.isEmpty) {
      final currentState = state;
      if (currentState is ProfileLoaded) {
        userId = currentState.userProfile.id;
      }
    }

    if (userId == null || userId.isEmpty) {
      print('❌ [DEBUG] User ID is null or empty!');
      throw Exception('User ID not found');
    }

    print('🆔 [DEBUG] User ID for goals: $userId');

    emit(ProfileLoading());
    try {
      await _goalService.updateGoals(goals, userId);

      final profile = await _profileService.getProfile();
      final freshGoals = await _goalService.getGoals();

      print('✅ [DEBUG] Goals updated successfully!');

      final loadedState = ProfileLoaded(
        userProfile: profile,
        goals: freshGoals,
        avatarUrl: profile.profile.imageUrl,
      );

      _lastLoaded = loadedState;
      emit(loadedState);
      emit(ProfileUpdateSuccess(message: 'Goals updated successfully!'));
    } catch (e) {
      print('❌ [DEBUG] updateGoals error: $e');
      emit(ProfileError(message: e.toString()));

      if (_lastLoaded != null) {
        emit(_lastLoaded!);
      }
      rethrow;
    }
  }

  // ========== 🔄 إعادة حساب الأهداف ==========
  Future<void> recalculateGoals() async {
    print('🔄 [DEBUG] recalculateGoals() called');
    emit(ProfileLoading());
    try {
      await _goalService.recalculateGoals();

      final profile = await _profileService.getProfile();
      final goals = await _goalService.getGoals();

      print('✅ [DEBUG] Goals recalculated successfully!');

      final loadedState = ProfileLoaded(
        userProfile: profile,
        goals: goals,
        avatarUrl: profile.profile.imageUrl,
      );

      _lastLoaded = loadedState;
      emit(loadedState);
      emit(ProfileUpdateSuccess(message: 'Goals recalculated successfully!'));
    } catch (e) {
      print('❌ [DEBUG] recalculateGoals error: $e');
      emit(ProfileError(message: e.toString()));

      if (_lastLoaded != null) {
        emit(_lastLoaded!);
      }
      rethrow;
    }
  }

  // ========== 🛠️ Helper Methods ==========

  String getGenderDisplay(String? gender) {
    if (gender == null) return 'Male';
    switch (gender.toUpperCase()) {
      case 'MALE':
        return 'Male';
      case 'FEMALE':
        return 'Female';
      default:
        return 'Male';
    }
  }

  String getActivityDisplay(String? activity) {
    if (activity == null) return 'Moderately Active';
    switch (activity.toUpperCase()) {
      case 'SEDENTARY':
        return 'Sedentary (Little to no exercise)';
      case 'LIGHTLY_ACTIVE':
        return 'Lightly Active (1-3 days/week)';
      case 'MODERATELY_ACTIVE':
        return 'Moderately Active (3-5 days/week)';
      case 'VERY_ACTIVE':
        return 'Very Active (6-7 days/week)';
      case 'ATHLETE':
        return 'Athlete / Heavy Trainer';
      default:
        return 'Moderately Active';
    }
  }

  String getGoalDisplay(String? goal) {
    if (goal == null) return 'Lose Weight';
    switch (goal.toUpperCase()) {
      case 'LOSE_WEIGHT':
        return 'Lose Weight';
      case 'MAINTAIN':
        return 'Maintain Weight';
      case 'GAIN_MUSCLE':
        return 'Gain Muscle';
      case 'IMPROVE_HEALTH':
        return 'Improve Health';
      default:
        return 'Lose Weight';
    }
  }

  String getDietDisplay(String? diet) {
    if (diet == null) return 'Balanced';
    switch (diet.toUpperCase()) {
      case 'MEDITERRANEAN':
        return 'Mediterranean';
      case 'BALANCED':
        return 'Balanced';
      case 'VEGAN':
        return 'Vegan';
      case 'PESCATARIAN':
        return 'Pescatarian';
      case 'KETO':
        return 'Keto';
      case 'VEGETARIAN':
        return 'Vegetarian';
      default:
        return 'Balanced';
    }
  }

  String getCookingSkillDisplay(String? skill) {
    if (skill == null) return 'Intermediate';
    switch (skill.toUpperCase()) {
      case 'BEGINNER':
        return 'Beginner';
      case 'INTERMEDIATE':
        return 'Intermediate';
      case 'ADVANCED':
        return 'Advanced';
      default:
        return 'Intermediate';
    }
  }
}