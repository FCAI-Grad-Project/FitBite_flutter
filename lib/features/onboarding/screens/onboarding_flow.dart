import 'package:flutter/material.dart';
import '../models/onboarding_model.dart';
import '../themes/onboarding_theme.dart';
import '../widgets/onboarding_widgets.dart';
import 'onboarding_screens.dart';

class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  int _currentStep = 1;
  static const int _totalSteps = 10;

  final OnboardingData _data = OnboardingData();
  final PageController _pageController = PageController();

  void _goNext() {
    if (_currentStep < _totalSteps) {
      setState(() => _currentStep++);
      _pageController.animateToPage(
        _currentStep - 1,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _goBack() {
    if (_currentStep > 1) {
      setState(() => _currentStep--);
      _pageController.animateToPage(
        _currentStep - 1,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _toggleAllergy(String value) {
    setState(() {
      if (value == 'none') {
        _data.allergies
          ..clear()
          ..add('none');
      } else {
        _data.allergies.remove('none');
        if (_data.allergies.contains(value)) {
          _data.allergies.remove(value);
        } else {
          _data.allergies.add(value);
        }
      }
    });
  }

  void _toggleCondition(String value) {
    setState(() {
      if (value == 'none') {
        _data.conditions
          ..clear()
          ..add('none');
      } else {
        _data.conditions.remove('none');
        if (_data.conditions.contains(value)) {
          _data.conditions.remove(value);
        } else {
          _data.conditions.add(value);
        }
      }
    });
  }

  List<Widget> get _screens => [
    GoalScreen(
      selected: _data.goal,
      onSelect: (v) => setState(() => _data.goal = v),
    ),
    GoalDetailsScreen(
      targetWeight: _data.targetWeight,
      pace: _data.pace,
      onWeightChange: (v) => setState(() => _data.targetWeight = v),
      onPaceSelect: (v) => setState(() => _data.pace = v),
    ),
    PhysicalProfileScreen(
      data: _data,
      onDataChanged: () => setState(() {}),
    ),
    ActivityLevelScreen(
      selected: _data.activityLevel,
      onSelect: (v) => setState(() => _data.activityLevel = v),
    ),
    DietTypeScreen(
      selected: _data.dietType,
      onSelect: (v) => setState(() => _data.dietType = v),
    ),
    AllergiesScreen(
      selected: _data.allergies,
      onToggle: _toggleAllergy,
    ),
    ConditionsScreen(
      selected: _data.conditions,
      onToggle: _toggleCondition,
    ),
    NutritionCookingScreen(
      cookingSkill: _data.cookingSkill,
      mealPrepTime: _data.mealPrepTime,
      onSkillSelect: (v) => setState(() => _data.cookingSkill = v),
      onPrepSelect: (v) => setState(() => _data.mealPrepTime = v),
    ),
    MotivationConnectScreen(
      motivation: _data.motivation,
      healthConnection: _data.healthConnection,
      onMotivationSelect: (v) => setState(() => _data.motivation = v),
      onConnectionSelect: (v) => setState(() => _data.healthConnection = v),
    ),
    DoneScreen(
      onSeePlan: () {
        // Navigate to main app
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Navigating to your personalised plan!')),
        );
      },
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDone = _currentStep == _totalSteps;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: cs.surfaceContainerHighest,
      body: SafeArea(
        child: Column(
          children: [
            // Status bar area
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formattedTime(),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: cs.onSurface,
                      fontFamily: 'DM Sans',
                    ),
                  ),
                  Text(
                    '● ● ▌',
                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            // Progress bar
            if (!isDone)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: OnboardingProgressBar(
                  current: _currentStep,
                  total: _totalSteps,
                ),
              ),
            // Content
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: _screens.map((screen) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                    child: screen,
                  );
                }).toList(),
              ),
            ),
            // Nav bar
            if (!isDone)
              OnboardingNavBar(
                showBack: _currentStep > 1,
                onBack: _goBack,
                onNext: _goNext,
              ),
          ],
        ),
      ),
    );
  }

  String _formattedTime() {
    final now = DateTime.now();
    final h = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final m = now.minute.toString().padLeft(2, '0');
    final period = now.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }
}
