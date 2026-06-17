

import 'package:flutter/material.dart';
import '../widgets/profile2.dart';
import '../widgets/shared.dart';
import '../widgets/profile1.dart';


class EditBodyTab extends StatefulWidget {
  final TextEditingController weightController;
  final TextEditingController heightController;
  final TextEditingController waistController;
  final String? selectedActivity;
  final String? selectedCookingSkill;
  final bool isEditing;
  final Function(String?) onActivityChanged;
  final Function(String?) onCookingSkillChanged;
  final Function(bool) onValidationChanged;

  const EditBodyTab({
    super.key,
    required this.weightController,
    required this.heightController,
    required this.waistController,
    required this.selectedActivity,
    required this.selectedCookingSkill,
    required this.isEditing,
    required this.onActivityChanged,
    required this.onCookingSkillChanged,
    required this.onValidationChanged,
  });

  @override
  State<EditBodyTab> createState() => _EditBodyTabState();
}

class _EditBodyTabState extends State<EditBodyTab> {
  String? _weightError;
  String? _heightError;
  String? _waistError;
  String? _activityError;
  String? _cookingSkillError;

  @override
  void initState() {
    super.initState();
    widget.weightController.addListener(_validateForm);
    widget.heightController.addListener(_validateForm);
    widget.waistController.addListener(_validateForm);
    WidgetsBinding.instance.addPostFrameCallback((_) => _validateForm());
  }

  @override
  void didUpdateWidget(covariant EditBodyTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedActivity != widget.selectedActivity ||
        oldWidget.selectedCookingSkill != widget.selectedCookingSkill) {
      _validateForm();
    }
  }

  @override
  void dispose() {
    widget.weightController.removeListener(_validateForm);
    widget.heightController.removeListener(_validateForm);
    widget.waistController.removeListener(_validateForm);
    super.dispose();
  }

  void _validateForm() {
    final weightError = ProfileValidators.validateWeight(widget.weightController.text);
    final heightError = ProfileValidators.validateHeight(widget.heightController.text);
    final waistError = ProfileValidators.validateWaist(widget.waistController.text);
    final activityError = ProfileValidators.validateActivityLevel(widget.selectedActivity);
    final cookingSkillError = ProfileValidators.validateCookingSkill(widget.selectedCookingSkill);

    if (mounted) {
      setState(() {
        _weightError = weightError;
        _heightError = heightError;
        _waistError = waistError;
        _activityError = activityError;
        _cookingSkillError = cookingSkillError;
      });
    }

    final isValid = weightError == null &&
        heightError == null &&
        waistError == null &&
        activityError == null &&
        cookingSkillError == null;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onValidationChanged(isValid);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ProfileSectionTitle(title: 'Current Weight'),
        GenericNumericField(
          controller: widget.weightController,
          readOnly: !widget.isEditing,
          hintText: '30-200',
          unitText: 'kg',
          icon: Icons.scale_outlined,
          errorText: _weightError,
        ),
        const SizedBox(height: 30),

        const ProfileSectionTitle(title: 'Height'),
        GenericNumericField(
          controller: widget.heightController,
          readOnly: !widget.isEditing,
          hintText: '100-220',
          unitText: 'cm',
          icon: Icons.height,
          errorText: _heightError,
        ),
        const SizedBox(height: 30),

        const ProfileSectionTitle(title: 'Waist'),
        GenericNumericField(
          controller: widget.waistController,
          readOnly: !widget.isEditing,
          hintText: '30-200 (Optional)',
          unitText: 'cm',
          icon: Icons.airline_seat_recline_extra_outlined,
          errorText: _waistError,
        ),
        const SizedBox(height: 30),

        const ProfileSectionTitle(title: 'Activity Level'),
        GenericDropdown<String>(
          value: widget.selectedActivity,
          items: const ['SEDENTARY', 'LIGHTLY_ACTIVE', 'MODERATELY_ACTIVE', 'VERY_ACTIVE', 'ATHLETE'],
          labelBuilder: (value) {
            switch (value) {
              case 'SEDENTARY': return 'Sedentary (Little to no exercise)';
              case 'LIGHTLY_ACTIVE': return 'Lightly Active (1-3 days/week)';
              case 'MODERATELY_ACTIVE': return 'Moderately Active (3-5 days/week)';
              case 'VERY_ACTIVE': return 'Very Active (6-7 days/week)';
              case 'ATHLETE': return 'Athlete / Heavy Trainer';
              default: return value;
            }
          },
          onChanged: widget.isEditing ? (val) => widget.onActivityChanged(val) : (val) {},
          icon: Icons.directions_run_outlined,
          hint: 'Select activity level',
          errorText: _activityError,
        ),
        const SizedBox(height: 30),

        const ProfileSectionTitle(title: 'Cooking Skills'),
        GenericDropdown<String>(
          value: widget.selectedCookingSkill,
          items: const ['BEGINNER', 'INTERMEDIATE', 'ADVANCED'],
          labelBuilder: (value) {
            switch (value) {
              case 'BEGINNER': return 'Beginner';
              case 'INTERMEDIATE': return 'Intermediate';
              case 'ADVANCED': return 'Advanced';
              default: return value;
            }
          },
          onChanged: widget.isEditing ? (val) => widget.onCookingSkillChanged(val) : (val) {},
          icon: Icons.restaurant_menu_outlined,
          hint: 'Select cooking skill',
          errorText: _cookingSkillError,
        ),
      ],
    );
  }
}