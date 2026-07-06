// lib/features/profile/cubit/profile_state.dart

part of 'profile_cubit.dart';

abstract class ProfileState extends Equatable {
  const ProfileState();

  @override
  List<Object?> get props => [];
}

class ProfileInitial extends ProfileState {}

class ProfileLoading extends ProfileState {}

class ProfileLoaded extends ProfileState {
  final UserProfile2 userProfile;
  final UserGoals2? goals;
  final String? avatarUrl;

  const ProfileLoaded({
    required this.userProfile,
    this.goals,
    this.avatarUrl,
  });

  ProfileLoaded copyWith({UserProfile2? userProfile, UserGoals2? goals, String? avatarUrl}) {
    return ProfileLoaded(
      userProfile: userProfile ?? this.userProfile,
      goals: goals ?? this.goals,
      avatarUrl: avatarUrl,
    );
  }

  @override
  List<Object?> get props => [userProfile, goals, avatarUrl];
}

class ProfileUpdateSuccess extends ProfileState {
  final String message;

  const ProfileUpdateSuccess({required this.message});

  @override
  List<Object> get props => [message];
}

class AvatarUploadSuccess extends ProfileState {
  final String imageUrl;

  const AvatarUploadSuccess({required this.imageUrl});

  @override
  List<Object> get props => [imageUrl];
}

class AvatarRemoveSuccess extends ProfileState {}

class ProfileError extends ProfileState {
  final String message;

  const ProfileError({required this.message});

  @override
  List<Object> get props => [message];
}