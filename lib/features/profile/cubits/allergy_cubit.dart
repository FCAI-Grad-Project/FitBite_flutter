
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../models/profile_model.dart';
import '../services/profile_service.dart';

part 'allargy_state.dart';

class AllergyCubit extends Cubit<AllergyState> {
  final AllergyService2 _allergyService;

  AllergyCubit({required AllergyService2 allergyService})
      : _allergyService = allergyService,
        super(AllergyInitial());

  // ========== 📥 جلب الحساسيات ==========
  Future<void> loadAllergies() async {
    emit(AllergyLoading());
    try {
      final allergies = await _allergyService.getAllergies();
      final allAvailable = AllergyService2.commonAllergies
          .map((e) => Allergy2(
        id: e['id']!,
        name: e['name']!,
        description: e['description'],
      ))
          .toList();

      emit(AllergyLoaded(
        allergies: allergies,
        allAvailableAllergies: allAvailable,
      ));
    } catch (e) {
      emit(AllergyError(message: e.toString()));
    }
  }

  // ========== 📤 إضافة حساسية ==========
  Future<void> addAllergy(String allergyId, String severity) async {
    final currentState = state;
    if (currentState is! AllergyLoaded) return;

    emit(AllergyLoading());
    try {
      await _allergyService.addAllergy(allergyId, severity);

      final updatedAllergies = await _allergyService.getAllergies();

      emit(AllergyLoaded(
        allergies: updatedAllergies,
        allAvailableAllergies: currentState.allAvailableAllergies,
      ));

      emit(AllergyUpdated(message: 'Allergy added successfully!'));

      await Future.delayed(const Duration(seconds: 1));
      emit(AllergyLoaded(
        allergies: updatedAllergies,
        allAvailableAllergies: currentState.allAvailableAllergies,
      ));
    } catch (e) {
      emit(AllergyError(message: e.toString()));
    }
  }

  // ========== 🗑️ حذف حساسية ==========
  Future<void> removeAllergy(String allergyId) async {
    final currentState = state;
    if (currentState is! AllergyLoaded) return;

    emit(AllergyLoading());
    try {
      await _allergyService.removeAllergy(allergyId);

      final updatedAllergies = await _allergyService.getAllergies();

      emit(AllergyLoaded(
        allergies: updatedAllergies,
        allAvailableAllergies: currentState.allAvailableAllergies,
      ));

      emit(AllergyUpdated(message: 'Allergy removed successfully!'));

      await Future.delayed(const Duration(seconds: 1));
      emit(AllergyLoaded(
        allergies: updatedAllergies,
        allAvailableAllergies: currentState.allAvailableAllergies,
      ));
    } catch (e) {
      emit(AllergyError(message: e.toString()));
    }
  }

  // ========== 🧹 إعادة تعيين ==========
  void reset() {
    emit(AllergyInitial());
  }

  // ========== 🛠️ Helper Methods ==========

  bool isAllergySelected(String allergyId, List<UserAllergy2> allergies) {
    return allergies.any((a) => a.allergy.id == allergyId);
  }

  String getAllergySeverity(String allergyId, List<UserAllergy2> allergies) {
    final found = allergies.firstWhere(
          (a) => a.allergy.id == allergyId,
      orElse: () => UserAllergy2(
        allergy: Allergy2(id: '', name: ''),
        severity: '',
      ),
    );
    return found.severity;
  }
}