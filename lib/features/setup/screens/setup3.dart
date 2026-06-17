

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

import '../cubits/profile_cubit.dart';
import '../widgets/profile_widget.dart';

import 'setup4.dart';




class ProfileSetup3Screen extends StatefulWidget {
  const ProfileSetup3Screen({super.key});

  @override
  State<ProfileSetup3Screen> createState() => _ProfileSetup3ScreenState();
}

class _ProfileSetup3ScreenState extends State<ProfileSetup3Screen> {
  static const Color primaryGreen = Color(0xFF78B13F);

  double height = 175;
  double weight = 70;
  String heightUnit = 'cm';
  String weightUnit = 'kg';
  int activityLevel = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.arrow_back, color: Colors.black87, size: 24),
                  ),
                ),
              ),
              const StepIndicator(currentStep: 3, totalSteps: 5),
              const SizedBox(height: 24),
              const Text(
                'Your Body Details',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 6),
              const Text(
                'This helps us personalize your plan',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 30),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RulerMeasurement(
                      icon: Icons.height,
                      label: 'Height',
                      initialValue: height,
                      min: 100,
                      max: 220,
                      units: const ['cm', 'ft'],
                      selectedUnit: heightUnit,
                      onValueChanged: (v) => setState(() => height = v),
                      onUnitChanged: (u) => setState(() => heightUnit = u),
                    ),
                    const SizedBox(height: 40),
                    RulerMeasurement(
                      icon: Icons.monitor_weight_outlined,
                      label: 'Weight',
                      initialValue: weight,
                      min: 30,
                      max: 200,
                      units: const ['kg', 'lb'],
                      selectedUnit: weightUnit,
                      onValueChanged: (v) => setState(() => weight = v),
                      onUnitChanged: (u) => setState(() => weightUnit = u),
                    ),
                    const SizedBox(height: 40),
                    ActivityLevel(
                      initialLevel: activityLevel,
                      onLevelChanged: (index) {
                        setState(() => activityLevel = index);
                      },
                    ),
                    const SizedBox(height: 40),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: CustomGradientButton(
                        text: 'Next',
                        onTap: () {
                          if (height < 100 || height > 220) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter a valid height (100-220 cm)')),
                            );
                            return;
                          }
                          if (weight < 30 || weight > 200) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter a valid weight (30-200 kg)')),
                            );
                            return;
                          }
                          context.read<ProfileCubit>().saveStep3Data(
                            height: height,
                            weight: weight,
                            activityLevel: activityLevel,
                          );
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const ProfileSetup4Screen()),
                          );
                        },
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


