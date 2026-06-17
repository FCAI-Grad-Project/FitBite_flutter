

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/allergy_cubit.dart';
 import 'allergy.dart';

 import '../models/profile_model.dart';

import '../widgets/shared.dart';
import '../widgets/profile3.dart';


class EditAllergiesPage extends StatefulWidget {
  const EditAllergiesPage({super.key});

  @override
  State<EditAllergiesPage> createState() => _EditAllergiesPageState();
}

class _EditAllergiesPageState extends State<EditAllergiesPage> {
  @override
  void initState() {
    super.initState();
    context.read<AllergyCubit>().loadAllergies();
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
        }
      },
      builder: (context, state) {
        if (state is AllergyLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (state is AllergyLoaded) {
          return _buildContent(context, state);
        }

        return Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Center(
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
          ),
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, AllergyLoaded state) {
    final userAllergies = state.allergies;
    final allAllergies = state.allAvailableAllergies;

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

                  // App Bar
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

                  // 🏷️ Allergies Chips
                  if (userAllergies.isNotEmpty)
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
                      children: userAllergies.map((userAllergy) {
                        final allergy = userAllergy.allergy;
                        return AllergiesChip(
                          label: allergy.name,
                          onRemove: () {
                            context.read<AllergyCubit>().removeAllergy(allergy.id);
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

                  // ➕ Add Allergies Button
                  OutlinedButton(
                    onPressed: () => _openAddAllergiesSheet(
                      context,
                      allAllergies,
                      userAllergies,
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      side: const BorderSide(color: Color(0xFFE0E0E0), width: 1.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      backgroundColor: Colors.white,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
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

                  // 📝 Note Box
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8F2),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFFE5D3), width: 1),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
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

            // 💾 Save Button
            Positioned(
              bottom: 24,
              left: 24,
              right: 24,
              child: CustomGradientButton(
                text: 'Save Changes',
                onTap: () {
                  Navigator.pop(context);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ========== 📋 Open Add Allergies Sheet ==========
  void _openAddAllergiesSheet(
      BuildContext context,
      List<Allergy2> allAllergies,
      List<UserAllergy2> selectedAllergies,
      ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => AllergiesSheet(
        allAllergies: allAllergies,
        selectedAllergies: selectedAllergies,
        onAddAllergy: (allergyId, severity) {
          context.read<AllergyCubit>().addAllergy(allergyId, severity);
        },
        onRemoveAllergy: (allergyId) {
          context.read<AllergyCubit>().removeAllergy(allergyId);
        },
      ),
    );
  }
}