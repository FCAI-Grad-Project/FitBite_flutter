// lib/features/profile/views/edit_personal_tab.dart

import 'package:flutter/material.dart';

import'../widgets/profile1.dart';
import'../widgets/profile2.dart';


import'../widgets/shared.dart';




class EditPersonalTab extends StatefulWidget {
  final TextEditingController usernameController;
  final TextEditingController birthDateController;
  final String? selectedGender;
  final int? age;
  final bool isEditing;
  final String? displayAvatarUrl;
  final Function(String?) onGenderChanged;
  final Function(String, int) onDateSelected;
  final Function(BuildContext) onAvatarEdit;
  final Function(bool) onValidationChanged;

  const EditPersonalTab({
    super.key,
    required this.usernameController,
    required this.birthDateController,
    required this.selectedGender,
    required this.age,
    required this.isEditing,
    this.displayAvatarUrl,
    required this.onGenderChanged,
    required this.onDateSelected,
    required this.onAvatarEdit,
    required this.onValidationChanged,
  });

  @override
  State<EditPersonalTab> createState() => _EditPersonalTabState();
}

class _EditPersonalTabState extends State<EditPersonalTab> {
  String? _usernameError;
  String? _birthDateError;
  String? _genderError;
  String? _ageError;

  @override
  void initState() {
    super.initState();
    widget.usernameController.addListener(_validateForm);
    widget.birthDateController.addListener(_validateForm);
    WidgetsBinding.instance.addPostFrameCallback((_) => _validateForm());
  }

  @override
  void didUpdateWidget(covariant EditPersonalTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedGender != widget.selectedGender ||
        oldWidget.age != widget.age) {
      _validateForm();
    }
  }

  @override
  void dispose() {
    widget.usernameController.removeListener(_validateForm);
    widget.birthDateController.removeListener(_validateForm);
    super.dispose();
  }

  void _validateForm() {
    final usernameError = ProfileValidators.validateUsername(widget.usernameController.text);
    final birthDateError = ProfileValidators.validateDateOfBirth(widget.birthDateController.text);
    final genderError = ProfileValidators.validateGender(widget.selectedGender);
    final ageError = ProfileValidators.validateAge(widget.age);

    if (mounted) {
      setState(() {
        _usernameError = usernameError;
        _birthDateError = birthDateError;
        _genderError = genderError;
        _ageError = ageError;
      });
    }

    final isValid = usernameError == null &&
        birthDateError == null &&
        genderError == null &&
        ageError == null;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onValidationChanged(isValid);
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final now = DateTime.now();
    final maxDate = DateTime(now.year - 18, now.month, now.day);
    final minDate = DateTime(now.year - 120, now.month, now.day);

    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: maxDate,
      firstDate: minDate,
      lastDate: maxDate,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: Color(0xFF7CB342)),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      final dateString =
          "${picked.day.toString().padLeft(2, '0')}/"
          "${picked.month.toString().padLeft(2, '0')}/"
          "${picked.year}";

      int age = now.year - picked.year;
      if (now.month < picked.month || (now.month == picked.month && now.day < picked.day)) {
        age--;
      }

      widget.onDateSelected(dateString, age);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _validateForm();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // ✅ تأكد إن isEditing بتجيلها القيمة الصح
    print('🔄 [DEBUG] EditPersonalTab build, isEditing: ${widget.isEditing}');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: ProfileAvatar(
            imageUrl: widget.displayAvatarUrl,
            onEditTap: () => widget.onAvatarEdit(context),
          ),
        ),
        const SizedBox(height: 28),

        const ProfileSectionTitle(title: 'Username'),
        CustomProfileField(
          controller: widget.usernameController,
          readOnly: !widget.isEditing, // ✅ يتحرر لما isEditing = true
          suffixIcon: widget.isEditing
              ? const Icon(Icons.edit_outlined, size: 20, color: Color(0xFF7CB342))
              : null,
          errorText: _usernameError,
        ),
        const SizedBox(height: 30),

        const ProfileSectionTitle(title: 'Date of Birth'),
        CustomProfileField(
          controller: widget.birthDateController,
          hintText: 'DD/MM/YYYY',
          readOnly: !widget.isEditing, // ✅ يتحرر لما isEditing = true
          onTap: widget.isEditing ? () => _selectDate(context) : null,
          suffixIcon: widget.isEditing
              ? const Icon(Icons.calendar_month_outlined, size: 20, color: Color(0xFF7CB342))
              : null,
          errorText: _birthDateError,
        ),
        const SizedBox(height: 8),

        AutoAgeCard(age: widget.age),
        if (_ageError != null) ...[
          const SizedBox(height: 4),
          Text(_ageError!, style: const TextStyle(color: Colors.red, fontSize: 12)),
        ],
        const SizedBox(height: 30),

        const ProfileSectionTitle(title: 'Gender'),
        Row(
          children: [
            Expanded(
              child: GenderButton(
                label: 'Male',
                value: 'MALE',
                isSelected: widget.selectedGender == 'MALE',
                onTap: widget.isEditing
                    ? () {
                  widget.onGenderChanged('MALE');
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _validateForm();
                  });
                }
                    : () {},
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: GenderButton(
                label: 'Female',
                value: 'FEMALE',
                isSelected: widget.selectedGender == 'FEMALE',
                onTap: widget.isEditing
                    ? () {
                  widget.onGenderChanged('FEMALE');
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _validateForm();
                  });
                }
                    : () {},
              ),
            ),
          ],
        ),
        if (_genderError != null) ...[
          const SizedBox(height: 4),
          Text(_genderError!, style: const TextStyle(color: Colors.red, fontSize: 12)),
        ],
        const SizedBox(height: 20),
      ],
    );
  }
}