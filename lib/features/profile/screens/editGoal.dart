

import 'package:flutter/material.dart';
import '../widgets/profile2.dart';
import '../widgets/shared.dart';
import '../widgets/profile1.dart';

class EditGoalTab extends StatefulWidget {
  final TextEditingController targetWeightController;
  final String? selectedGoal;
  final String? selectedDiet;
  final String? selectedPace;
  final bool isSaving;
  final bool isEditing;
  final bool isFormValid;
  final Function(String?) onGoalChanged;
  final Function(String?) onDietChanged;
  final Function(String?) onPaceChanged;
  final Function(bool) onValidationChanged;
  final VoidCallback onSaveAndRecalculate;

  const EditGoalTab({
    super.key,
    required this.targetWeightController,
    required this.selectedGoal,
    required this.selectedDiet,
    required this.selectedPace,
    required this.isSaving,
    required this.isEditing,
    required this.isFormValid,
    required this.onGoalChanged,
    required this.onDietChanged,
    required this.onPaceChanged,
    required this.onValidationChanged,
    required this.onSaveAndRecalculate,
  });

  @override
  State<EditGoalTab> createState() => _EditGoalTabState();
}

class _EditGoalTabState extends State<EditGoalTab> {
  String? _targetWeightError;
  String? _goalError;
  String? _dietError;
  String? _paceError;

  @override
  void initState() {
    super.initState();
    widget.targetWeightController.addListener(_validateForm);
    WidgetsBinding.instance.addPostFrameCallback((_) => _validateForm());
  }

  @override
  void didUpdateWidget(covariant EditGoalTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedGoal != widget.selectedGoal ||
        oldWidget.selectedDiet != widget.selectedDiet ||
        oldWidget.selectedPace != widget.selectedPace) {
      _validateForm();
    }
  }

  @override
  void dispose() {
    widget.targetWeightController.removeListener(_validateForm);
    super.dispose();
  }

  void _validateForm() {
    final targetWeightError = ProfileValidators.validateTargetWeight(widget.targetWeightController.text);
    final goalError = ProfileValidators.validateGoalType(widget.selectedGoal);
    final dietError = ProfileValidators.validateDietaryType(widget.selectedDiet);
    final paceError = ProfileValidators.validateProgressPace(widget.selectedPace);

    if (mounted) {
      setState(() {
        _targetWeightError = targetWeightError;
        _goalError = goalError;
        _dietError = dietError;
        _paceError = paceError;
      });
    }

    final isValid = targetWeightError == null &&
        goalError == null &&
        dietError == null &&
        paceError == null;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onValidationChanged(isValid);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ProfileSectionTitle(title: 'Primary Goal'),
        GenericDropdown<String>(
          value: widget.selectedGoal,
          items: const ['LOSE_WEIGHT', 'MAINTAIN', 'GAIN_MUSCLE', 'IMPROVE_HEALTH'],
          labelBuilder: (value) {
            switch (value) {
              case 'LOSE_WEIGHT': return 'Lose Weight';
              case 'MAINTAIN': return 'Maintain Weight';
              case 'GAIN_MUSCLE': return 'Gain Muscle';
              case 'IMPROVE_HEALTH': return 'Improve Health';
              default: return value;
            }
          },
          onChanged: widget.isEditing ? (val) => widget.onGoalChanged(val) : (val) {},
          icon: Icons.track_changes_outlined,
          hint: 'Select your goal',
          errorText: _goalError,
        ),
        const SizedBox(height: 45),

        const ProfileSectionTitle(title: 'Target Weight'),
        GenericNumericField(
          controller: widget.targetWeightController,
          readOnly: !widget.isEditing,
          hintText: '30-300',
          unitText: 'kg',
          icon: Icons.ads_click,
          errorText: _targetWeightError,
        ),
        const SizedBox(height: 45),

        const ProfileSectionTitle(title: 'Dietary Preference'),
        GenericDropdown<String>(
          value: widget.selectedDiet,
          items: const ['MEDITERRANEAN', 'BALANCED', 'VEGAN', 'PESCATARIAN', 'KETO', 'VEGETARIAN'],
          labelBuilder: (value) {
            switch (value) {
              case 'MEDITERRANEAN': return 'Mediterranean';
              case 'BALANCED': return 'Balanced';
              case 'VEGAN': return 'Vegan';
              case 'PESCATARIAN': return 'Pescatarian';
              case 'KETO': return 'Keto';
              case 'VEGETARIAN': return 'Vegetarian';
              default: return value;
            }
          },
          onChanged: widget.isEditing ? (val) => widget.onDietChanged(val) : (val) {},
          icon: Icons.bakery_dining_outlined,
          hint: 'Select dietary preference',
          errorText: _dietError,
        ),
        const SizedBox(height: 45),

        const ProfileSectionTitle(title: 'Progress Pace'),
        GenericDropdown<String>(
          value: widget.selectedPace,
          items: const ['SLOW', 'BALANCED', 'FAST'],
          labelBuilder: (value) {
            switch (value) {
              case 'SLOW': return 'Slow & Steady';
              case 'BALANCED': return 'Balanced (Recommended)';
              case 'FAST': return 'Fast / Aggressive';
              default: return value;
            }
          },
          onChanged: widget.isEditing ? (val) => widget.onPaceChanged(val) : (val) {},
          icon: Icons.speed_outlined,
          hint: 'Select progress pace',
          errorText: _paceError,
        ),

        if (widget.isEditing) ...[
          const SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: widget.isSaving ? null : widget.onSaveAndRecalculate,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7CB342),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: widget.isSaving
                  ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : const Text(
                'Save & Recalculate',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F8F1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE0EFE0)),
            ),
            child: Row(
              children: const [
                Icon(Icons.info_outline, color: Color(0xFF7CB342), size: 18),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Saves all changes and recalculates your daily calorie and macronutrient targets.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF2E7D32)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}