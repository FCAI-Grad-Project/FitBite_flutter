import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/profile_cubit.dart';
import '../models/profile_model.dart';
import '../widgets/shared.dart';
import 'photo_sheet.dart';
import 'edit_body_screen.dart';
import 'edit_goal_screen.dart';
import 'edit_personal_screen.dart';
import '../../nutration/services/body_service.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  String _currentTab = 'Personal';
  bool _isEditing = false;

  ProfileLoaded? _lastLoaded;
  String? _tempAvatarPath;

  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _birthDateController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _waistController = TextEditingController();
  final TextEditingController _targetWeightController = TextEditingController();

  String? _selectedGender;
  String? _selectedActivity;
  String? _selectedCookingSkill;
  String? _selectedGoal;
  String? _selectedDiet;
  String? _selectedPace;
  int? _age;

  String _weightUnit = 'kg';
  String _heightUnit = 'cm';
  String _waistUnit = 'cm';

  bool _isSaving = false;
  bool _isPersonalValid = true;
  bool _isBodyValid = true;
  bool _isGoalValid = true;

  String? _convertDateToISO(String? date) {
    if (date == null || date.isEmpty) return null;
    if (RegExp(r'^\d{4}-\d{1,2}-\d{1,2}$').hasMatch(date)) return date;
    final parts = date.split('/');
    if (parts.length != 3) return date;
    return '${parts[2]}-${parts[1]}-${parts[0]}';
  }

  String? _convertISOToDisplay(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    if (iso.contains('/')) return iso;
    final datePart = iso.split('T').first;
    final parts = datePart.split('-');
    if (parts.length != 3) return iso;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  String? _mapActivityLevel(String? value) {
    if (value == 'ATHLETE') return 'EXTRA_ACTIVE';
    return value;
  }

  String? _mapProgressPace(String? value) {
    if (value == 'SLOW') return 'RELAXED';
    if (value == 'FAST') return 'AGGRESSIVE';
    return value;
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    final state = context.read<ProfileCubit2>().state;
    if (state is ProfileLoaded) {
      _lastLoaded = state;
      _fillControllers(state);
    }
  }

  void _fillControllers(ProfileLoaded state) {
    final profile = state.userProfile.profile;
    final goals = state.goals;

    _usernameController.text = profile.name ?? '';
    _birthDateController.text = _convertISOToDisplay(profile.dateOfBirth) ?? '';
    _weightController.text = profile.weight?.toString() ?? '';
    _heightController.text = profile.height?.toString() ?? '';
    _waistController.text = profile.waistCm?.toString() ?? '';
    _targetWeightController.text = goals?.targetWeight?.toString() ?? '';

    _selectedGender = profile.gender;
    _selectedActivity = _mapActivityLevel(profile.activityLevel);
    _selectedCookingSkill = profile.cookingSkill;
    _selectedGoal = goals?.goalType;
    _selectedDiet = goals?.dietaryType;
    _selectedPace = _mapProgressPace(profile.progressPace);
    _age = profile.age;

    _weightUnit = 'kg';
    _heightUnit = 'cm';
    _waistUnit = 'cm';
  }

  bool get _isFormValid => _isPersonalValid && _isBodyValid && _isGoalValid;

  void _toggleEditMode() {
    setState(() {
      _isEditing = !_isEditing;
      if (!_isEditing && _lastLoaded != null) {
        _fillControllers(_lastLoaded!);
        _tempAvatarPath = null;
      }
    });
  }

  String? get _displayAvatarUrl => _tempAvatarPath ?? _lastLoaded?.avatarUrl;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileCubit2, ProfileState>(
      listener: (context, state) {
        if (state is ProfileError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: Colors.red),
          );
        }
        if (state is AvatarUploadSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Photo updated!'), backgroundColor: Colors.green),
          );
        }
        if (state is AvatarRemoveSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Photo removed!'), backgroundColor: Colors.green),
          );
        }
        if (state is ProfileLoaded) {
          _lastLoaded = state;
          _fillControllers(state);
        }
      },
      builder: (context, state) {
        if (state is ProfileLoading && _lastLoaded == null) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        if (_lastLoaded != null) {
          return _buildEditContent();
        }

        return Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Failed to load profile'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => context.read<ProfileCubit2>().loadProfile(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEditContent() {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.arrow_back, size: 24, color: Color(0xFF0F3A20)),
                  ),
                  GestureDetector(
                    onTap: _toggleEditMode,
                    child: Text(
                      _isEditing ? 'Cancel' : 'Edit',
                      style: TextStyle(
                        color: _isEditing ? Colors.red : const Color(0xFF7CB342),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ProfileTabBar(
                activeTab: _currentTab,
                onTabChanged: (newTab) => setState(() => _currentTab = newTab),
              ),
              const SizedBox(height: 28),
              if (_currentTab == 'Personal') ...[
                EditPersonalTab(
                  usernameController: _usernameController,
                  birthDateController: _birthDateController,
                  selectedGender: _selectedGender,
                  age: _age,
                  isEditing: _isEditing,
                  displayAvatarUrl: _displayAvatarUrl,
                  onGenderChanged: (value) => setState(() => _selectedGender = value),
                  onDateSelected: (date, age) => setState(() {
                    _birthDateController.text = date;
                    _age = age;
                  }),
                  onAvatarEdit: _handleAvatarEdit,
                  onValidationChanged: (isValid) => setState(() => _isPersonalValid = isValid),
                ),
              ] else if (_currentTab == 'Body') ...[
                EditBodyTab(
                  weightController: _weightController,
                  heightController: _heightController,
                  waistController: _waistController,
                  selectedActivity: _selectedActivity,
                  selectedCookingSkill: _selectedCookingSkill,
                  isEditing: _isEditing,
                  onActivityChanged: (value) => setState(() => _selectedActivity = value),
                  onCookingSkillChanged: (value) => setState(() => _selectedCookingSkill = value),
                  onValidationChanged: (isValid) => setState(() => _isBodyValid = isValid),
                  weightUnit: _weightUnit,
                  heightUnit: _heightUnit,
                  waistUnit: _waistUnit,
                  onWeightUnitChanged: (unit) {
                    final v = double.tryParse(_weightController.text);
                    if (v != null) {
                      final converted = unit == 'lb' ? v * 2.20462 : v * 0.453592;
                      _weightController.text = converted.toStringAsFixed(1);
                    }
                    setState(() => _weightUnit = unit);
                  },
                  onHeightUnitChanged: (unit) {
                    final v = double.tryParse(_heightController.text);
                    if (v != null) {
                      final converted = unit == 'ft' ? v * 0.0328084 : v * 30.48;
                      _heightController.text = converted.toStringAsFixed(2);
                    }
                    setState(() => _heightUnit = unit);
                  },
                  onWaistUnitChanged: (unit) {
                    final v = double.tryParse(_waistController.text);
                    if (v != null) {
                      final converted = unit == 'in' ? v * 0.393701 : v * 2.54;
                      _waistController.text = converted.toStringAsFixed(1);
                    }
                    setState(() => _waistUnit = unit);
                  },
                ),
              ] else if (_currentTab == 'Goal') ...[
                EditGoalTab(
                  targetWeightController: _targetWeightController,
                  selectedGoal: _selectedGoal,
                  selectedDiet: _selectedDiet,
                  selectedPace: _selectedPace,
                  isEditing: _isEditing,
                  onGoalChanged: (value) => setState(() => _selectedGoal = value),
                  onDietChanged: (value) => setState(() => _selectedDiet = value),
                  onPaceChanged: (value) => setState(() => _selectedPace = value),
                  onValidationChanged: (isValid) => setState(() => _isGoalValid = isValid),
                ),
              ],
              if (_isEditing) ...[
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveAndRecalculate,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7CB342),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Save',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ],
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveAndRecalculate() async {
    if (!_isFormValid) {
      final invalidTab = !_isPersonalValid
          ? 'Personal'
          : (!_isBodyValid ? 'Body' : 'Goal');
      setState(() => _currentTab = invalidTab);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please fix validation errors in "$invalidTab" tab.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final snapshotGoalType = _selectedGoal?.toUpperCase();
    final snapshotDiet = _selectedDiet?.toUpperCase();
    final snapshotTargetWeight = double.tryParse(_targetWeightController.text);

    setState(() => _isSaving = true);
    final cubit = context.read<ProfileCubit2>();

    try {
      final isoDate = _convertDateToISO(_birthDateController.text);
      final timeZone = _lastLoaded?.userProfile.profile.timeZone ?? 'UTC';

      double? weight = double.tryParse(_weightController.text);
      if (weight != null && _weightUnit == 'lb') weight = weight * 0.453592;

      double? height = double.tryParse(_heightController.text);
      if (height != null && _heightUnit == 'ft') height = height * 30.48;

      double? waist = double.tryParse(_waistController.text);
      if (waist != null && _waistUnit == 'in') waist = waist * 2.54;

      final profileData = ProfileData2(
        name: _usernameController.text.isNotEmpty ? _usernameController.text : null,
        gender: _selectedGender?.toUpperCase(),
        dateOfBirth: isoDate,
        height: height,
        weight: weight,
        waistCm: waist,
        activityLevel: _selectedActivity?.toUpperCase(),
        cookingSkill: _selectedCookingSkill?.toUpperCase(),
        progressPace: _selectedPace?.toUpperCase(),
        timeZone: timeZone,
      );

      await cubit.updateProfile(profileData);

      // Home's "Current Weight" reads today's body-log entry in preference
      // to profile.weight (see DashboardCubit), so a weight/height/waist
      // edit here has to also land in today's body log — otherwise Home
      // keeps showing whatever was last logged there until the user makes
      // a separate body-measurement entry.
      if (weight != null || height != null || waist != null) {
        try {
          final bodyService = BodyService();
          final today = DateTime.now();
          final existing = await bodyService.getBodyForDate(today);
          final syncWeight = weight ?? existing?.weightKg;
          final syncHeight = height ?? existing?.heightCm;
          final syncWaist = waist ?? existing?.waistCm;
          if (syncWeight != null && syncHeight != null && syncWaist != null) {
            await bodyService.saveBodyLog(
              today, syncWeight, syncHeight, syncWaist,
              existingId: existing?.id,
            );
          }
        } catch (_) {
          // Best-effort — profile save already succeeded either way.
        }
      }

      String? goalsError;
      if (snapshotGoalType != null || snapshotDiet != null || snapshotTargetWeight != null) {
        try {
          final goals = UserGoals2(
            goalType: snapshotGoalType,
            targetWeight: snapshotTargetWeight,
            dietaryType: snapshotDiet,
          );
          await cubit.updateGoals(goals);
        } catch (e) {
          goalsError = e.toString();
        }
      }

      setState(() => _isEditing = false);

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        goalsError != null
            ? SnackBar(
                content: Text('Profile saved, but goal update failed: $goalsError'),
                backgroundColor: Colors.orange,
              )
            : const SnackBar(
                content: Text('Profile saved successfully!'),
                backgroundColor: Colors.green,
              ),
      );
    } catch (e) {
      if (_lastLoaded != null) _fillControllers(_lastLoaded!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _handleAvatarEdit(BuildContext context) async {
    if (!_isEditing) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please tap Edit first to change photo.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final cubit = context.read<ProfileCubit2>();

    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ChangeProfilePhotoSheet(
        currentImageUrl: _lastLoaded?.avatarUrl,
      ),
    );

    if (result == 'remove') {
      setState(() => _tempAvatarPath = null);
      try {
        await cubit.removeAvatar();
      } catch (_) {
        // error shown via ProfileError listener
      }
    } else if (result != null && result.startsWith('/')) {
      setState(() => _tempAvatarPath = result);
      try {
        // uploadAvatar() already re-fetches profile+goals and emits the
        // refreshed ProfileLoaded state itself — a follow-up loadProfile()
        // call here would be redundant.
        await cubit.uploadAvatar(File(result));
        if (mounted) setState(() => _tempAvatarPath = null);
      } catch (_) {
        if (mounted) setState(() => _tempAvatarPath = null);
      }
    }
  }
}
