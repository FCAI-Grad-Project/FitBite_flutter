// lib/features/profile/cubit/allergy_state.dart

part of 'allergy_cubit.dart';

abstract class AllergyState extends Equatable {
  const AllergyState();

  @override
  List<Object?> get props => [];
}

class AllergyInitial extends AllergyState {}

class AllergyLoading extends AllergyState {}

class AllergyLoaded extends AllergyState {
  final List<UserAllergy2> allergies;
  final List<Allergy2> allAvailableAllergies;

  const AllergyLoaded({
    required this.allergies,
    required this.allAvailableAllergies,
  });

  @override
  List<Object?> get props => [allergies, allAvailableAllergies];
}

class AllergyUpdated extends AllergyState {
  final String message;

  const AllergyUpdated({required this.message});

  @override
  List<Object> get props => [message];
}

class AllergyError extends AllergyState {
  final String message;

  const AllergyError({required this.message});

  @override
  List<Object> get props => [message];
}
