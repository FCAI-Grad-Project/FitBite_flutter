

import '../widgets/widgetSetup4.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';


import '../cubits/profile_cubit.dart';

import '../widgets/profile_widget.dart';
import '../service/profile_service.dart';

import 'setup5.dart';
import 'allgerysheet.dart';




class ProfileSetup4Screen extends StatefulWidget {
  const ProfileSetup4Screen({super.key});

  @override
  State<ProfileSetup4Screen> createState() => _ProfileSetup4ScreenState();
}

class _ProfileSetup4ScreenState extends State<ProfileSetup4Screen> {
  static const Color primaryGreen = Color(0xFF78B13F);

  // Measurements
  double waistline = 90;
  double targetWeight = 75;
  String waistUnit = 'cm';
  String weightUnit = 'kg';

  // Allergies
  List<String> selectedAllergyNames = [];
  List<String> selectedAllergyIds = [];

  // دالة التحويل
  void _convertNamesToIds() {
    selectedAllergyIds = selectedAllergyNames
        .map((name) => AllergyService.getAllergyIdByName(name))
        .where((id) => id != null)
        .cast<String>()
        .toList();
    print('✅ Converted: $selectedAllergyNames → $selectedAllergyIds');
  }

  void _openAllergiesSheet() async {
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AllergiesSheet(
        selectedAllergies: selectedAllergyNames,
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
        allergyIds: selectedAllergyIds, // IDs مش أسماء
      );
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfileSetup5Screen()),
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
        child: SingleChildScrollView(
          child: Column(
            children: [
              // Back Button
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

              // Step Indicator
              const StepIndicator(currentStep: 4, totalSteps: 5),
              const SizedBox(height: 24),

              // Header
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
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 20),

              // Main Content
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Ruler Measurement 1
                    RulerMeasurement(
                      icon: Icons.straighten,
                      label: 'Waistline',
                      initialValue: waistline,
                      min: 30,
                      max: 200,
                      units: const ['cm', 'ft'],
                      selectedUnit: waistUnit,
                      onValueChanged: (v) => setState(() => waistline = v),
                      onUnitChanged: (u) => setState(() => waistUnit = u),
                    ),
                    const SizedBox(height: 40),

                    // Ruler Measurement 2
                    RulerMeasurement(
                      icon: Icons.track_changes,
                      label: 'Target Weight',
                      initialValue: targetWeight,
                      min: 30,
                      max: 300,
                      units: const ['kg', 'lb'],
                      selectedUnit: weightUnit,
                      onValueChanged: (v) => setState(() => targetWeight = v),
                      onUnitChanged: (u) => setState(() => weightUnit = u),
                    ),
                    const SizedBox(height: 50),

                    // Allergies Section
                    AllergiesSection(
                      selectedAllergyNames: selectedAllergyNames,
                      onAddAllergy: _openAllergiesSheet,
                      onRemoveAllergy: _removeAllergy,
                      primaryGreen: primaryGreen,
                    ),
                    const SizedBox(height: 40),

                    // Next Button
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
    );
  }
}













