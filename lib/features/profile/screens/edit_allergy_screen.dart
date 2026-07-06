import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/allergy_cubit.dart';
import 'allergy.dart';
import '../models/profile_model.dart';
import '../widgets/shared.dart';
import '../widgets/allergy_chip.dart';

class EditAllergiesPage extends StatefulWidget {
  const EditAllergiesPage({super.key});

  @override
  State<EditAllergiesPage> createState() => _EditAllergiesPageState();
}

class _EditAllergiesPageState extends State<EditAllergiesPage> {
  // Local staging area — nothing here hits the network until "Save Changes"
  // is tapped, which diffs this against the server's last-known list and
  // commits in one batch (see AllergyCubit.saveAllergyChanges). Previously
  // every tap on a chip called addAllergy/removeAllergy immediately, so
  // allergies were persisted (and a toast shown) before the user ever
  // pressed Save.
  List<UserAllergy2>? _pending;
  List<UserAllergy2>? _lastLoadedAllergies;
  List<Allergy2>? _lastAllAvailableAllergies;

  @override
  void initState() {
    super.initState();
    context.read<AllergyCubit>().loadAllergies();
  }

  bool get _hasChanges {
    final pending = _pending;
    final loaded = _lastLoadedAllergies;
    if (pending == null || loaded == null) return false;
    final pendingIds = pending.map((a) => a.allergy.id).toSet();
    final loadedIds = loaded.map((a) => a.allergy.id).toSet();
    return pendingIds.length != loadedIds.length || !pendingIds.containsAll(loadedIds);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AllergyCubit, AllergyState>(
      listener: (context, state) {
        if (state is AllergyError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: Colors.red),
          );
        }
        if (state is AllergyUpdated) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: Colors.green),
          );
          Navigator.pop(context);
        }
        if (state is AllergyLoaded) {
          _lastLoadedAllergies = state.allergies;
          _lastAllAvailableAllergies = state.allAvailableAllergies;
          // Only seed the local staging list on first load — later
          // AllergyLoaded emissions (e.g. mid-save) shouldn't clobber
          // in-progress local edits.
          _pending ??= List.from(state.allergies);
        }
      },
      builder: (context, state) {
        if (state is AllergyLoading && _pending == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (state is AllergyLoaded || _pending != null) {
          final allAvailable = state is AllergyLoaded
              ? state.allAvailableAllergies
              : (_lastAllAvailableAllergies ?? const <Allergy2>[]);
          return _buildContent(context, allAvailable);
        }

        return Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('No allergies data available'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => context.read<AllergyCubit>().loadAllergies(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, List<Allergy2> allAllergies) {
    final userAllergies = _pending ?? const <UserAllergy2>[];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: const Icon(Icons.arrow_back, size: 24, color: Color(0xFF0F3A20)),
                      ),
                      const SizedBox(width: 16),
                      const Text(
                        'Edit Allergies & Intolerances',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF9E9E9E),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                  const Text(
                    'YOUR ALLERGIES',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF757575),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (userAllergies.isNotEmpty)
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
                      children: userAllergies.map((userAllergy) {
                        final allergy = userAllergy.allergy;
                        return AllergiesChip(
                          label: allergy.name,
                          onRemove: () {
                            setState(() {
                              _pending = List.from(userAllergies)
                                ..removeWhere((a) => a.allergy.id == allergy.id);
                            });
                          },
                        );
                      }).toList(),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: const Text(
                        'No allergies added yet. Add your allergies below.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  const SizedBox(height: 30),
                  OutlinedButton(
                    onPressed: () => _openAddAllergiesSheet(context, allAllergies),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      side: const BorderSide(color: Color(0xFFE0E0E0), width: 1.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      backgroundColor: Colors.white,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add, color: Color(0xFF1A1A1A), size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Add Allergies',
                          style: TextStyle(
                            color: Color(0xFF1A1A1A),
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 35),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8F2),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFFE5D3), width: 1),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.warning_amber_rounded,
                            color: Color(0xFFE65100),
                            size: 20,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Note',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFE65100),
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'These restrictions will be applied when generating your meal plans and recipe suggestions.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFFBF360C),
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 120),
                ],
              ),
            ),
            Positioned(
              bottom: 24,
              left: 24,
              right: 24,
              child: CustomGradientButton(
                text: 'Save Changes',
                onTap: () => _saveChanges(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _saveChanges(BuildContext context) {
    if (!_hasChanges) {
      Navigator.pop(context);
      return;
    }
    final finalIds = (_pending ?? const <UserAllergy2>[]).map((a) => a.allergy.id).toList();
    context.read<AllergyCubit>().saveAllergyChanges(finalIds);
  }

  void _openAddAllergiesSheet(BuildContext context, List<Allergy2> allAllergies) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => AllergiesSheet(
        allAllergies: allAllergies,
        selectedIds: (_pending ?? const <UserAllergy2>[]).map((a) => a.allergy.id).toList(),
        onAdd: (allergyId) {
          final allergy = allAllergies.firstWhere((a) => a.id == allergyId);
          setState(() {
            _pending = List.from(_pending ?? const <UserAllergy2>[])
              ..add(UserAllergy2(allergy: allergy, severity: 'LOW'));
          });
        },
        onRemove: (allergyId) {
          setState(() {
            _pending = List.from(_pending ?? const <UserAllergy2>[])
              ..removeWhere((a) => a.allergy.id == allergyId);
          });
        },
      ),
    );
  }
}
