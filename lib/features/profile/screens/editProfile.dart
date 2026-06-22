

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/profile_cubit.dart';

import '';
import '../models/profile_model.dart';

import '../widgets/shared.dart';
import'photosheet.dart';
import 'editBody.dart';
import 'editGoal.dart';
import 'editpersonal.dart';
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

  bool _isSaving = false;
  bool _isPersonalValid = false;
  bool _isBodyValid = false;
  bool _isGoalValid = false;

  // ✅ تحويل التاريخ للصيغة المطلوبة (YYYY-M-D)
  String? _convertDateToISO(String? date) {
    if (date == null || date.isEmpty) return null;

    // لو بالفعل YYYY-M-D
    if (RegExp(r'^\d{4}-\d{1,2}-\d{1,2}$').hasMatch(date)) {
      return date;
    }

    // لو DD/MM/YYYY → YYYY-M-D
    final parts = date.split('/');
    if (parts.length != 3) return date;

    final day = parts[0]; // مش بنضيف padLeft
    final month = parts[1]; // مش بنضيف padLeft
    final year = parts[2];

    return '$year-$month-$day';  // ✅ 2005-6-19
  }

  String? _convertISOToDisplay(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    if (iso.contains('/')) return iso;

    final datePart = iso.split('T').first;
    final parts = datePart.split('-');
    if (parts.length != 3) return iso;

    final year = parts[0];
    final month = parts[1];
    final day = parts[2];

    return '$day/$month/$year';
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
    _selectedActivity = profile.activityLevel;
    _selectedCookingSkill = profile.cookingSkill;
    _selectedGoal = goals?.goalType;
    _selectedDiet = goals?.dietaryType;
    _selectedPace = profile.progressPace;
    _age = profile.age;
  }

  bool get _isFormValid => _isPersonalValid && _isBodyValid && _isGoalValid;

  void _toggleEditMode() {
    print('🔄 [DEBUG] _toggleEditMode() called, isEditing: $_isEditing → ${!_isEditing}');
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
        if (state is ProfileUpdateSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: Colors.green),
          );
        }
        if (state is AvatarUploadSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Photo updated!'), backgroundColor: Colors.green),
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
                ),
              ] else if (_currentTab == 'Goal') ...[
                EditGoalTab(
                  targetWeightController: _targetWeightController,
                  selectedGoal: _selectedGoal,
                  selectedDiet: _selectedDiet,
                  selectedPace: _selectedPace,
                  isSaving: _isSaving,
                  isEditing: _isEditing,
                  isFormValid: _isFormValid,
                  onGoalChanged: (value) => setState(() => _selectedGoal = value),
                  onDietChanged: (value) => setState(() => _selectedDiet = value),
                  onPaceChanged: (value) => setState(() => _selectedPace = value),
                  onValidationChanged: (isValid) => setState(() => _isGoalValid = isValid),
                  onSaveAndRecalculate: _saveAndRecalculate,
                ),
              ],

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================
  // ✅ Save + Recalculate
  // ============================================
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

    setState(() => _isSaving = true);

    try {
      // ✅ التاريخ بالصيغة المطلوبة: YYYY-M-D
      final isoDate = _convertDateToISO(_birthDateController.text);
      print('🔍 [DEBUG] Converted date: $isoDate');

      final timeZone = _lastLoaded?.userProfile.profile.timeZone ?? 'UTC';

      final profileData = ProfileData2(
        name: _usernameController.text.isNotEmpty ? _usernameController.text : null,
        gender: _selectedGender?.toUpperCase(),
        dateOfBirth: isoDate, // ✅ 2005-6-19
        height: double.tryParse(_heightController.text),
        weight: double.tryParse(_weightController.text),
        waistCm: double.tryParse(_waistController.text),
        activityLevel: _selectedActivity?.toUpperCase(),
        cookingSkill: _selectedCookingSkill?.toUpperCase(),
        progressPace: _selectedPace?.toUpperCase(),
        timeZone: timeZone,
      );

      print('📤 [DEBUG] Profile data being sent:');
      print('  - name: ${profileData.name}');
      print('  - gender: ${profileData.gender}');
      print('  - dateOfBirth: ${profileData.dateOfBirth}');
      print('  - height: ${profileData.height}');
      print('  - weight: ${profileData.weight}');
      print('  - waistCm: ${profileData.waistCm}');
      print('  - activityLevel: ${profileData.activityLevel}');
      print('  - cookingSkill: ${profileData.cookingSkill}');
      print('  - progressPace: ${profileData.progressPace}');
      print('  - timeZone: ${profileData.timeZone}');

      await context.read<ProfileCubit2>().updateProfile(profileData);

      if (_targetWeightController.text.isNotEmpty) {
        final goals = UserGoals2(
          goalType: _selectedGoal?.toUpperCase(),
          targetWeight: double.tryParse(_targetWeightController.text),
          dietaryType: _selectedDiet?.toUpperCase(),
        );
        await context.read<ProfileCubit2>().updateGoals(goals);
      }

      await context.read<ProfileCubit2>().recalculateGoals();

      setState(() => _isEditing = false);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Profile saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('❌ Save error: $e');
      if (_lastLoaded != null) {
        _fillControllers(_lastLoaded!);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Error: $e'), backgroundColor: Colors.red),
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

    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ChangeProfilePhotoSheet(
        currentImageUrl: _lastLoaded?.avatarUrl,
      ),
    );

    if (result == 'remove') {
      // TODO: Implement remove avatar
    } else if (result != null && result.startsWith('/')) {
      setState(() => _tempAvatarPath = result);

      try {
        await context.read<ProfileCubit2>().uploadAvatar(File(result));
        await context.read<ProfileCubit2>().loadProfile();
        setState(() => _tempAvatarPath = null);
      } catch (e) {
        print('❌ Avatar upload error: $e');
        setState(() => _tempAvatarPath = null);
      }
    }
  }
}