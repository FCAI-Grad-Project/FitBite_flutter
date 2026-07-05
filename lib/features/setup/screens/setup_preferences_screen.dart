import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import '../cubits/profile_cubit.dart';
import '../widgets/setup_common_widgets.dart';
import 'review.dart';
import '../widgets/preference_widgets.dart';

class SetupPreferencesScreen extends StatefulWidget {
  const SetupPreferencesScreen({super.key});

  @override
  State<SetupPreferencesScreen> createState() => _SetupPreferencesScreenState();
}

class _SetupPreferencesScreenState extends State<SetupPreferencesScreen> {
  static const Color primaryGreen = Color(0xFF8BC53F);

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
      'iconAsset': 'assets/images/Pescatarian icon_setup.svg',
    },
    {
      'title': 'Keto',
      'subtitle': 'High fat, very low carb diet',
      'icon': Icons.local_fire_department,
      'iconAsset': 'assets/images/Keto icon_setup.svg',
    },
  ];

  final List<Map<String, dynamic>> skills = [
    {
      'title': 'Beginner',
      'icon': Icons.egg_outlined,
      'iconAsset': 'assets/images/bignner_setup.svg',
      'tintIcon': false,
    },
    {
      'title': 'Intermediate',
      'icon': Icons.restaurant,
      'iconAsset': 'assets/images/intermediate_setup.svg',
      'tintIcon': false,
    },
    {
      'title': 'Advanced',
      'icon': Icons.outdoor_grill_outlined,
      'iconAsset': 'assets/images/advanced_setup.svg',
      'tintIcon': false,
    },
  ];

  final List<Map<String, dynamic>> paces = [
    {'title': 'Relaxed', 'icon': Icons.spa_outlined},
    {'title': 'Balanced', 'icon': Icons.speed},
    {'title': 'Aggressive', 'icon': Icons.bolt},
  ];

  bool _validateSelections() {
    if (selectedDiet.isEmpty ||
        selectedSkill.isEmpty ||
        selectedProgressPace.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select all options')),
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
            const StepIndicator(currentStep: 5, totalSteps: 5),
            const SizedBox(height: 24),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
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
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DietList(
                            diets: diets,
                            selectedDiet: selectedDiet,
                            onDietSelected: (diet) =>
                                setState(() => selectedDiet = diet),
                            primaryGreen: primaryGreen,
                          ),
                          const SizedBox(height: 25),
                          OptionSelector(
                            title: 'Cooking Skill',
                            titleIcon: Icons.restaurant,
                            options: skills,
                            selectedOption: selectedSkill,
                            onOptionSelected: (skill) =>
                                setState(() => selectedSkill = skill),
                            primaryGreen: primaryGreen,
                          ),
                          const SizedBox(height: 25),
                          OptionSelector(
                            title: 'Progress Pace',
                            titleIcon: Icons.speed,
                            options: paces,
                            selectedOption: selectedProgressPace,
                            onOptionSelected: (pace) =>
                                setState(() => selectedProgressPace = pace),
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
