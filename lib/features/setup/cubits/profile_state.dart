// lib/features/setup/cubits/profile_state.dart

import 'package:equatable/equatable.dart';

abstract class ProfileState extends Equatable {
  const ProfileState();

  @override
  List<Object?> get props => [];
}

class ProfileInitial extends ProfileState {
  const ProfileInitial();
}

class ProfileLoading extends ProfileState {
  const ProfileLoading();
}

// مضاف هنا الـ timeZone
class Step1DataSaved extends ProfileState {
  final String username;
  final DateTime dob;
  final String gender;
  final String? avatarUrl;
  final String timeZone;

  const Step1DataSaved({
    required this.username,
    required this.dob,
    required this.gender,
    this.avatarUrl,
    required this.timeZone,
  });

  @override
  List<Object?> get props => [username, dob, gender, avatarUrl, timeZone];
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

// مضاف هنا الـ progressPace
class Step5DataSaved extends ProfileState {
  final String diet;
  final String cookingSkill;
  final String progressPace;

  const Step5DataSaved({
    required this.diet,
    required this.cookingSkill,
    required this.progressPace,
  });

  @override
  List<Object> get props => [diet, cookingSkill, progressPace];
}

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