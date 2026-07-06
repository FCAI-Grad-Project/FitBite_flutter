import '../widgets/allergy_widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

import '../cubits/profile_cubit.dart';
import '../widgets/setup_common_widgets.dart';
import '../service/profile_service.dart';

import 'setup_preferences_screen.dart';
import 'allergy_sheet.dart';

class SetupTargetsScreen extends StatefulWidget {
  const SetupTargetsScreen({super.key});

  @override
  State<SetupTargetsScreen> createState() => _SetupTargetsScreenState();
}

class _SetupTargetsScreenState extends State<SetupTargetsScreen> {
  static const Color primaryGreen = Color(0xFF8BC53F);

  double waistline = 90;
  double targetWeight = 75;
  String waistUnit = 'cm';
  String weightUnit = 'kg';

  List<String> selectedAllergyNames = [];
  List<String> selectedAllergyIds = [];

  void _convertNamesToIds() {
    selectedAllergyIds = selectedAllergyNames
        .map((name) => AllergyService.getAllergyIdByName(name))
        .where((id) => id != null)
        .cast<String>()
        .toList();
  }

  void _openAllergiesSheet() async {
    // Fetch the real allergy catalog first so the sheet only offers names
    // that actually exist server-side, and so getAllergyIdByName resolves
    // to a current, valid ID instead of the stale hardcoded fallback.
    List<String> catalogNames = [];
    try {
      final catalog = await AllergyService().getAllergyCatalog();
      catalogNames = catalog.map((a) => a['name']!).toList();
    } catch (_) {
      // Offline/error — sheet falls back to its own default list below.
    }
    if (!mounted) return;

    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AllergiesSheet(
        selectedAllergies: selectedAllergyNames,
        availableAllergyNames: catalogNames,
      ),
    );
    if (result != null) {
      setState(() {
        selectedAllergyNames = result;
        _convertNamesToIds();
      });
    }
  }

  void _removeAllergy(String allergyName) {
    setState(() {
      selectedAllergyNames.remove(allergyName);
      _convertNamesToIds();
    });
  }

  bool _validateMeasurements() {
    if (waistline < 30 || waistline > 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid waistline (30-200 cm)'),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }
    if (targetWeight < 30 || targetWeight > 300) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid target weight (30-300 kg)'),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }
    return true;
  }

  void _goToNextStep() {
    if (_validateMeasurements()) {
      context.read<ProfileCubit>().saveStep4Data(
        waistline: waistline,
        targetWeight: targetWeight,
        allergyIds: selectedAllergyIds,
      );
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SetupPreferencesScreen()),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _convertNamesToIds();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(
                    Icons.arrow_back,
                    color: Colors.black87,
                    size: 24,
                  ),
                ),
              ),
            ),
            const StepIndicator(currentStep: 4, totalSteps: 5),
            const SizedBox(height: 24),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const Text(
                      'Your Preferences',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Help us personalize your experience',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RulerMeasurement(
                            icon: Icons.straighten,
                            label: 'Waistline',
                            initialValue: waistline,
                            min: 30,
                            max: 200,
                            units: const ['cm', 'ft'],
                            selectedUnit: waistUnit,
                            onValueChanged: (v) =>
                                setState(() => waistline = v),
                            onUnitChanged: (u) => setState(() => waistUnit = u),
                          ),
                          const SizedBox(height: 40),
                          RulerMeasurement(
                            icon: Icons.track_changes,
                            label: 'Target Weight',
                            initialValue: targetWeight,
                            min: 30,
                            max: 300,
                            units: const ['kg', 'lb'],
                            selectedUnit: weightUnit,
                            onValueChanged: (v) =>
                                setState(() => targetWeight = v),
                            onUnitChanged: (u) =>
                                setState(() => weightUnit = u),
                          ),
                          const SizedBox(height: 50),
                          AllergiesSection(
                            selectedAllergyNames: selectedAllergyNames,
                            onAddAllergy: _openAllergiesSheet,
                            onRemoveAllergy: _removeAllergy,
                            primaryGreen: primaryGreen,
                          ),
                          const SizedBox(height: 40),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: CustomGradientButton(
                              text: 'Next',
                              onTap: _goToNextStep,
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
