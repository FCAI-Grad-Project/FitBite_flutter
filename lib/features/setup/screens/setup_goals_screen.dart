import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import '../cubits/profile_cubit.dart';
import '../widgets/setup_common_widgets.dart';
import 'setup_body_screen.dart';

class SetupGoalsScreen extends StatefulWidget {
  const SetupGoalsScreen({super.key});

  @override
  State<SetupGoalsScreen> createState() => _SetupGoalsScreenState();
}

class _SetupGoalsScreenState extends State<SetupGoalsScreen> {
  static const Color primaryGreen = Color(0xFF8BC53F);
  String selectedGoal = 'Lose Weight';

  final List<Map<String, dynamic>> goals = [
    {
      'title': 'Lose Weight',
      'subtitle': 'Burn fat & improve health',
      'icon': Icons.directions_run,
    },
    {
      'title': 'Build Muscle',
      'subtitle': 'Increase strength & muscle mass',
      'icon': Icons.directions_run,
    },
    {
      'title': 'Maintain Weight',
      'subtitle': 'Stay fit & maintain my weight',
      'icon': Icons.self_improvement,
    },
    {
      'title': 'Improve Health',
      'subtitle': 'Boost energy & feel better',
      'icon': Icons.favorite_border,
    },
  ];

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
            const StepIndicator(currentStep: 2, totalSteps: 5),
            const SizedBox(height: 28),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const Text(
                      'Your Goals',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'What do you want to achieve?',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                    const SizedBox(height: 40),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      child: Column(
                        children: [
                          ...List.generate(goals.length, (index) {
                            final goal = goals[index];
                            final isSelected = selectedGoal == goal['title'];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: GestureDetector(
                                onTap: () => setState(
                                  () => selectedGoal = goal['title'],
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFFF0FAF0)
                                        : Colors.white,
                                    border: Border.all(
                                      color: isSelected
                                          ? primaryGreen
                                          : const Color(0xFFE0E0E0),
                                      width: isSelected ? 1.5 : 1,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? const Color(0xFFE8F5E9)
                                              : const Color(0xFFF5F5F5),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Icon(
                                          goal['icon'] as IconData,
                                          color: isSelected
                                              ? primaryGreen
                                              : Colors.grey,
                                          size: 24,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              goal['title'] as String,
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600,
                                                color: isSelected
                                                    ? Colors.black87
                                                    : Colors.black87,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              goal['subtitle'] as String,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        width: 22,
                                        height: 22,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: isSelected
                                                ? primaryGreen
                                                : const Color(0xFFE0E0E0),
                                            width: 2,
                                          ),
                                          color: isSelected
                                              ? primaryGreen
                                              : Colors.white,
                                        ),
                                        child: isSelected
                                            ? const Icon(
                                                Icons.check,
                                                color: Colors.white,
                                                size: 14,
                                              )
                                            : null,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: CustomGradientButton(
                              text: 'Next',
                              onTap: () {
                                if (selectedGoal.isNotEmpty) {
                                  context.read<ProfileCubit>().saveStep2Data(
                                    goal: selectedGoal,
                                  );
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const SetupBodyScreen(),
                                    ),
                                  );
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Please select a goal'),
                                    ),
                                  );
                                }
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
          ],
        ),
      ),
    );
  }
}
