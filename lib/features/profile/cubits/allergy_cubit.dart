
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

  // The allergy picker (profile/screens/allergy.dart) fires one
  // addAllergy/removeAllergy call per tap, and users naturally tap several
  // chips in quick succession. addAllergy/removeAllergy used to bail out
  // immediately with `if (state is! AllergyLoaded) return;` — but the very
  // first call's own `emit(AllergyLoading())` flips the state away from
  // AllergyLoaded, so every tap that landed while an earlier one was still
  // in flight got silently dropped (e.g. selecting 6 items could leave
  // only 2-3 actually saved, with no error shown, since the UI's local
  // checkbox state was set optimistically regardless).
  //
  // Fix: chain every add/remove onto a single queue so they always run
  // one at a time, in order, and none are ever skipped. _lastLoaded (not
  // the possibly-transient `state`) is what each queued op reads for
  // context, so a later op still has the right data even while an earlier
  // one's Loading/Updated emissions are in flight.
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

  // ========== 📤 إضافة حساسية ==========
  Future<void> addAllergy(String allergyId, String severity) {
    return _enqueue(() async {
      final base = _lastLoaded;
      if (base == null) return;

      emit(AllergyLoading());
      try {
        await _allergyService.addAllergy(allergyId, severity);

        final updatedAllergies = await _allergyService.getAllergies();

        _lastLoaded = AllergyLoaded(
          allergies: updatedAllergies,
          allAvailableAllergies: base.allAvailableAllergies,
        );
        emit(_lastLoaded!);
        emit(AllergyUpdated(message: 'Allergy added successfully!'));
        emit(_lastLoaded!);
      } catch (e) {
        emit(AllergyError(message: e.toString()));
      }
    });
  }

  // ========== 🗑️ حذف حساسية ==========
  Future<void> removeAllergy(String allergyId) {
    return _enqueue(() async {
      final base = _lastLoaded;
      if (base == null) return;

      emit(AllergyLoading());
      try {
        await _allergyService.removeAllergy(allergyId);

        final updatedAllergies = await _allergyService.getAllergies();

        _lastLoaded = AllergyLoaded(
          allergies: updatedAllergies,
          allAvailableAllergies: base.allAvailableAllergies,
        );
        emit(_lastLoaded!);
        emit(AllergyUpdated(message: 'Allergy removed successfully!'));
        emit(_lastLoaded!);
      } catch (e) {
        emit(AllergyError(message: e.toString()));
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