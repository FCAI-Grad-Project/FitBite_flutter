

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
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

  // Unit state from parent
  final String weightUnit;
  final String heightUnit;
  final String waistUnit;
  final ValueChanged<String> onWeightUnitChanged;
  final ValueChanged<String> onHeightUnitChanged;
  final ValueChanged<String> onWaistUnitChanged;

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
    this.weightUnit = 'kg',
    this.heightUnit = 'cm',
    this.waistUnit = 'cm',
    required this.onWeightUnitChanged,
    required this.onHeightUnitChanged,
    required this.onWaistUnitChanged,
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
        oldWidget.selectedCookingSkill != widget.selectedCookingSkill ||
        oldWidget.weightUnit != widget.weightUnit ||
        oldWidget.heightUnit != widget.heightUnit ||
        oldWidget.waistUnit != widget.waistUnit) {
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

  // Convert displayed value to base unit (kg / cm) for validation
  String _toKg(String text) {
    if (widget.weightUnit == 'kg') return text;
    final v = double.tryParse(text);
    if (v == null) return text;
    return (v * 0.453592).toStringAsFixed(1);
  }

  String _toCmFromHeight(String text) {
    if (widget.heightUnit == 'cm') return text;
    final v = double.tryParse(text);
    if (v == null) return text;
    return (v * 30.48).toStringAsFixed(1);
  }

  String _toCmFromWaist(String text) {
    if (widget.waistUnit == 'cm') return text;
    final v = double.tryParse(text);
    if (v == null) return text;
    return (v * 2.54).toStringAsFixed(1);
  }

  void _validateForm() {
    final weightError = ProfileValidators.validateWeight(_toKg(widget.weightController.text));
    final heightError = ProfileValidators.validateHeight(_toCmFromHeight(widget.heightController.text));
    final waistError = ProfileValidators.validateWaist(_toCmFromWaist(widget.waistController.text));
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
        _SectionRow(
          title: 'Current Weight',
          unitOptions: const ['kg', 'lb'],
          selectedUnit: widget.weightUnit,
          isEditing: widget.isEditing,
          onUnitChanged: widget.onWeightUnitChanged,
        ),
        GenericNumericField(
          controller: widget.weightController,
          readOnly: !widget.isEditing,
          hintText: widget.weightUnit == 'kg' ? '30–200' : '66–441',
          unitText: widget.weightUnit,
          icon: Icons.scale_outlined,
          errorText: _weightError,
        ),
        const SizedBox(height: 30),

        _SectionRow(
          title: 'Height',
          unitOptions: const ['cm', 'ft'],
          selectedUnit: widget.heightUnit,
          isEditing: widget.isEditing,
          onUnitChanged: widget.onHeightUnitChanged,
        ),
        GenericNumericField(
          controller: widget.heightController,
          readOnly: !widget.isEditing,
          hintText: widget.heightUnit == 'cm' ? '100–220' : '3.3–7.2',
          unitText: widget.heightUnit,
          icon: Icons.height,
          errorText: _heightError,
        ),
        const SizedBox(height: 30),

        _SectionRow(
          title: 'Waist',
          unitOptions: const ['cm', 'in'],
          selectedUnit: widget.waistUnit,
          isEditing: widget.isEditing,
          onUnitChanged: widget.onWaistUnitChanged,
        ),
        GenericNumericField(
          controller: widget.waistController,
          readOnly: !widget.isEditing,
          hintText: widget.waistUnit == 'cm' ? '30–200 (Optional)' : '12–79 (Optional)',
          unitText: widget.waistUnit,
          icon: Icons.straighten,
          iconWidget: SvgPicture.asset(
            'assets/images/waist.svg',
            width: 20,
            height: 20,
            colorFilter: const ColorFilter.mode(
              Color(0xFF7CB342),
              BlendMode.srcIn,
            ),
          ),
          errorText: _waistError,
        ),
        const SizedBox(height: 30),

        const ProfileSectionTitle(title: 'Activity Level'),
        GenericDropdown<String>(
          value: widget.selectedActivity,
          items: const ['SEDENTARY', 'LIGHTLY_ACTIVE', 'MODERATELY_ACTIVE', 'VERY_ACTIVE', 'EXTRA_ACTIVE'],
          labelBuilder: (value) {
            switch (value) {
              case 'SEDENTARY': return 'Sedentary (Little to no exercise)';
              case 'LIGHTLY_ACTIVE': return 'Lightly Active (1-3 days/week)';
              case 'MODERATELY_ACTIVE': return 'Moderately Active (3-5 days/week)';
              case 'VERY_ACTIVE': return 'Very Active (6-7 days/week)';
              case 'EXTRA_ACTIVE': return 'Athlete / Heavy Trainer';
              default: return value;
            }
          },
          onChanged: widget.isEditing ? (val) => widget.onActivityChanged(val) : null,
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
          onChanged: widget.isEditing ? (val) => widget.onCookingSkillChanged(val) : null,
          icon: Icons.restaurant_menu_outlined,
          hint: 'Select cooking skill',
          errorText: _cookingSkillError,
        ),
      ],
    );
  }
}

// ─── Section title row with unit toggle ────────────────────────────────────

class _SectionRow extends StatelessWidget {
  final String title;
  final List<String> unitOptions;
  final String selectedUnit;
  final bool isEditing;
  final ValueChanged<String> onUnitChanged;

  const _SectionRow({
    required this.title,
    required this.unitOptions,
    required this.selectedUnit,
    required this.isEditing,
    required this.onUnitChanged,
  });

  static const _green = Color(0xFF7CB342);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A1A1A),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF0F0F0),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: unitOptions.map((opt) {
                final isSelected = opt == selectedUnit;
                return GestureDetector(
                  onTap: isEditing && !isSelected ? () => onUnitChanged(opt) : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                      color: isSelected ? _green : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      opt,
                      style: TextStyle(
                        color: isSelected ? Colors.white : const Color(0xFF888888),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
