import 'package:flutter/material.dart';
import '../widgets/profile_form_widgets.dart';
import '../widgets/shared.dart';
import '../widgets/profile_menu_card.dart';

class EditGoalTab extends StatefulWidget {
  final TextEditingController targetWeightController;
  final String? selectedGoal;
  final String? selectedDiet;
  final String? selectedPace;
  final bool isEditing;
  final Function(String?) onGoalChanged;
  final Function(String?) onDietChanged;
  final Function(String?) onPaceChanged;
  final Function(bool) onValidationChanged;

  const EditGoalTab({
    super.key,
    required this.targetWeightController,
    required this.selectedGoal,
    required this.selectedDiet,
    required this.selectedPace,
    required this.isEditing,
    required this.onGoalChanged,
    required this.onDietChanged,
    required this.onPaceChanged,
    required this.onValidationChanged,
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
          items: const ['LOSE_WEIGHT', 'MAINTAIN', 'GAIN_MUSCLE'],
          labelBuilder: (value) {
            switch (value) {
              case 'LOSE_WEIGHT': return 'Lose Weight';
              case 'MAINTAIN': return 'Maintain Weight';
              case 'GAIN_MUSCLE': return 'Gain Muscle';
              default: return value;
            }
          },
          onChanged: widget.isEditing ? (val) => widget.onGoalChanged(val) : null,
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
          items: const ['MEDITERRANEAN', 'BALANCED', 'VEGAN', 'PESCATARIAN', 'KETO'],
          labelBuilder: (value) {
            switch (value) {
              case 'MEDITERRANEAN': return 'Mediterranean';
              case 'BALANCED': return 'Balanced';
              case 'VEGAN': return 'Vegan';
              case 'PESCATARIAN': return 'Pescatarian';
              case 'KETO': return 'Keto';
              default: return value;
            }
          },
          onChanged: widget.isEditing ? (val) => widget.onDietChanged(val) : null,
          icon: Icons.bakery_dining_outlined,
          hint: 'Select dietary preference',
          errorText: _dietError,
        ),
        const SizedBox(height: 45),

        const ProfileSectionTitle(title: 'Progress Pace'),
        GenericDropdown<String>(
          value: widget.selectedPace,
          items: const ['RELAXED', 'BALANCED', 'AGGRESSIVE'],
          labelBuilder: (value) {
            switch (value) {
              case 'RELAXED': return 'Slow & Steady';
              case 'BALANCED': return 'Balanced (Recommended)';
              case 'AGGRESSIVE': return 'Fast / Aggressive';
              default: return value;
            }
          },
          onChanged: widget.isEditing ? (val) => widget.onPaceChanged(val) : null,
          icon: Icons.speed_outlined,
          hint: 'Select progress pace',
          errorText: _paceError,
        ),
      ],
    );
  }
}
