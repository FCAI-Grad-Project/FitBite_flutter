
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../models/profile_model.dart';
import '../services/profile_service.dart';

part 'allergy_state.dart';

class AllergyCubit extends Cubit<AllergyState> {
  final AllergyService2 _allergyService;

  AllergyCubit({required AllergyService2 allergyService})
      : _allergyService = allergyService,
        super(AllergyInitial());

  // The allergy picker (profile/screens/allergy.dart) and the main edit
  // page only edit a local, in-memory selection now — nothing hits the
  // network until the user taps "Save Changes", which calls
  // saveAllergyChanges below with the final desired set. That diffs
  // against the server's last-known list and fires exactly the add/remove
  // calls needed, once, instead of one network call (and one toast) per
  // tap.
  AllergyLoaded? _lastLoaded;
  Future<void> _opQueue = Future.value();

  Future<void> _enqueue(Future<void> Function() op) {
    final result = _opQueue.then((_) => op());
    // Keep the queue alive even if this op throws, so later queued ops
    // still run instead of the chain dying on the first failure.
    _opQueue = result.catchError((_) {});
    return result;
  }

  // ========== 📥 جلب الحساسيات ==========
  Future<void> loadAllergies() async {
    emit(AllergyLoading());
    try {
      final allergies = await _allergyService.getAllergies();
      final allAvailable = await _allergyService.getAllergyCatalog();

      _lastLoaded = AllergyLoaded(
        allergies: allergies,
        allAvailableAllergies: allAvailable,
      );
      emit(_lastLoaded!);
    } catch (e) {
      emit(AllergyError(message: e.toString()));
    }
  }

  // ========== 💾 حفظ كل التغييرات دفعة واحدة ==========
  // [finalIds] is the complete desired set of allergy IDs after all local
  // edits. Existing allergies keep their current severity; anything new
  // is added at 'LOW' (this UI has no severity picker).
  Future<void> saveAllergyChanges(List<String> finalIds) {
    return _enqueue(() async {
      final base = _lastLoaded;
      if (base == null) return;

      final currentIds = base.allergies.map((a) => a.allergy.id).toSet();
      final targetIds = finalIds.toSet();
      final toAdd = targetIds.difference(currentIds);
      final toRemove = currentIds.difference(targetIds);

      if (toAdd.isEmpty && toRemove.isEmpty) {
        emit(AllergyUpdated(message: 'No changes to save.'));
        emit(base);
        return;
      }

      emit(AllergyLoading());
      try {
        for (final id in toRemove) {
          await _allergyService.removeAllergy(id);
        }
        for (final id in toAdd) {
          await _allergyService.addAllergy(id, 'LOW');
        }

        final updatedAllergies = await _allergyService.getAllergies();

        _lastLoaded = AllergyLoaded(
          allergies: updatedAllergies,
          allAvailableAllergies: base.allAvailableAllergies,
        );
        emit(_lastLoaded!);
        emit(AllergyUpdated(message: 'Allergies updated successfully!'));
        emit(_lastLoaded!);
      } catch (e) {
        emit(AllergyError(message: e.toString()));
        if (_lastLoaded != null) emit(_lastLoaded!);
      }
    });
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