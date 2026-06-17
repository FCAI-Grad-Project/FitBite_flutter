// lib/cubit/profile_state.dart

import 'package:equatable/equatable.dart';

// ============= STATES =============
abstract class ProfileState extends Equatable {
  const ProfileState();

  @override
  List<Object?> get props => [];
}

// Initial state
class ProfileInitial extends ProfileState {
  const ProfileInitial();
}

// Loading states
class ProfileLoading extends ProfileState {
  const ProfileLoading();
}

// Step data saved states
class Step1DataSaved extends ProfileState {
  final String username;
  final DateTime dob;
  final String gender;
  final String? avatarUrl;

  const Step1DataSaved({
    required this.username,
    required this.dob,
    required this.gender,
    this.avatarUrl,
  });

  @override
  List<Object?> get props => [username, dob, gender, avatarUrl];
}

class Step2DataSaved extends ProfileState {
  final String goal;

  const Step2DataSaved({required this.goal});

  @override
  List<Object> get props => [goal];
}

class Step3DataSaved extends ProfileState {
  final double height;
  final double weight;
  final int activityLevel;

  const Step3DataSaved({
    required this.height,
    required this.weight,
    required this.activityLevel,
  });

  @override
  List<Object> get props => [height, weight, activityLevel];
}

class Step4DataSaved extends ProfileState {
  final double waistline;
  final double targetWeight;
  final List<String> allergyIds;

  const Step4DataSaved({
    required this.waistline,
    required this.targetWeight,
    required this.allergyIds,
  });

  @override
  List<Object> get props => [waistline, targetWeight, allergyIds];
}

class Step5DataSaved extends ProfileState {
  final String diet;
  final String cookingSkill;

  const Step5DataSaved({
    required this.diet,
    required this.cookingSkill,
  });

  @override
  List<Object> get props => [diet, cookingSkill];
}

// Submit states
class ProfileSubmitting extends ProfileState {
  const ProfileSubmitting();
}

class ProfileSetupSuccess extends ProfileState {
  final String message;
  const ProfileSetupSuccess(this.message);

  @override
  List<Object> get props => [message];
}

class ProfileSetupError extends ProfileState {
  final String error;
  const ProfileSetupError(this.error);

  @override
  List<Object> get props => [error];
}

class AllergyAddedSuccess extends ProfileState {
  final String allergyName;
  const AllergyAddedSuccess(this.allergyName);

  @override
  List<Object> get props => [allergyName];
}

class AllergyAddError extends ProfileState {
  final String allergyName;
  final String error;
  const AllergyAddError({required this.allergyName, required this.error});

  @override
  List<Object> get props => [allergyName, error];
}