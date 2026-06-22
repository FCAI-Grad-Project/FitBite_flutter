
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import '../cubits/profile_cubit.dart';
import '../widgets/profile_widget.dart';
import 'review.dart';
import '../widgets/widgetSetup5.dart';

class ProfileSetup5Screen extends StatefulWidget {
  const ProfileSetup5Screen({super.key});

  @override
  State<ProfileSetup5Screen> createState() => _ProfileSetup5ScreenState();
}

class _ProfileSetup5ScreenState extends State<ProfileSetup5Screen> {
  static const Color primaryGreen = Color(0xFF78B13F);

  String selectedDiet = 'Mediterranean';
  String selectedSkill = 'Intermediate';
  String selectedProgressPace = 'Balanced';

  final List<Map<String, dynamic>> diets = [
    {
      'title': 'Mediterranean',
      'subtitle': 'Whole foods, plant-based, healthy fats...',
      'icon': Icons.eco,
    },
    {
      'title': 'Balanced',
      'subtitle': 'Moderate macros, all food groups',
      'icon': Icons.balance,
    },
    {
      'title': 'Vegan',
      'subtitle': 'Plant-based only, no animal products',
      'icon': Icons.grass,
    },
    {
      'title': 'Pescatarian',
      'subtitle': 'Vegetarian + fish & seafood',
      'icon': Icons.set_meal,
    },
    {
      'title': 'Keto',
      'subtitle': 'High fat, very low carb diet',
      'icon': Icons.local_fire_department,
    },
  ];

  final List<Map<String, dynamic>> skills = [
    {'title': 'Beginner', 'icon': Icons.egg_outlined},
    {'title': 'Intermediate', 'icon': Icons.restaurant},
    {'title': 'Advanced', 'icon': Icons.outdoor_grill_outlined},
  ];

  final List<Map<String, dynamic>> paces = [
    {'title': 'Relaxed', 'icon': Icons.spa_outlined},
    {'title': 'Balanced', 'icon': Icons.speed},
    {'title': 'Aggressive', 'icon': Icons.bolt},
  ];

  bool _validateSelections() {
    if (selectedDiet.isEmpty || selectedSkill.isEmpty || selectedProgressPace.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select all options'),
        ),
      );
      return false;
    }
    return true;
  }

  void _goToNextStep() {
    if (_validateSelections()) {
      context.read<ProfileCubit>().saveStep5Data(
        diet: selectedDiet,
        cookingSkill: selectedSkill,
        progressPace: selectedProgressPace,
      );

      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ReviewDetailsScreen()),
      );
    }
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
              const StepIndicator(currentStep: 5, totalSteps: 5),
              const SizedBox(height: 24),

              // Header
              const Text(
                'Almost there!',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'A few last details.',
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
                    // Diet Preference
                    DietList(
                      diets: diets,
                      selectedDiet: selectedDiet,
                      onDietSelected: (diet) => setState(() => selectedDiet = diet),
                      primaryGreen: primaryGreen,
                    ),
                    const SizedBox(height: 25),

                    // Cooking Skill
                    OptionSelector(
                      title: 'Cooking Skill',
                      titleIcon: Icons.restaurant,
                      options: skills,
                      selectedOption: selectedSkill,
                      onOptionSelected: (skill) => setState(() => selectedSkill = skill),
                      primaryGreen: primaryGreen,
                    ),
                    const SizedBox(height: 25),

                    // Progress Pace
                    OptionSelector(
                      title: 'Progress Pace',
                      titleIcon: Icons.speed,
                      options: paces,
                      selectedOption: selectedProgressPace,
                      onOptionSelected: (pace) => setState(() => selectedProgressPace = pace),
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


