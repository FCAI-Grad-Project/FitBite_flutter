// lib/features/setup/screens/profile_screens.dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../cubits/profile_cubit.dart';
import '../cubits/profile_state.dart';
import '../widgets/profile_widget.dart';
import '../service/profile_service.dart';
import '../../../features/nutration/screens/nutrationHome.dart'; // استيراد HomeScreen

// ============= SCREEN 1 =============
class ProfileSetup1Screen extends StatefulWidget {
  const ProfileSetup1Screen({super.key});

  @override
  State<ProfileSetup1Screen> createState() => _ProfileSetup1ScreenState();
}

class _ProfileSetup1ScreenState extends State<ProfileSetup1Screen> {
  static const Color primaryGreen = Color(0xFF78B13F);
  final TextEditingController _usernameController = TextEditingController();
  String selectedGender = '';
  DateTime? selectedDate;
  String? _avatarUrl;
  File? _selectedImage;
  final _formKey = GlobalKey<FormState>();
  bool _isUploading = false;

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
      setState(() => _isUploading = true);
      try {
        final avatarService = AvatarService();
        final url = await avatarService.uploadAvatar(_selectedImage!);
        setState(() => _avatarUrl = url);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Image uploaded successfully!')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to upload image: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isUploading = false);
      }
    }
  }

  bool _validateAndSave() {
    if (!_formKey.currentState!.validate()) return false;
    if (selectedGender.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your gender')),
      );
      return false;
    }
    if (selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your date of birth')),
      );
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: () => Navigator.maybePop(context),
                    child: const Icon(Icons.arrow_back, color: Colors.black87, size: 24),
                  ),
                ),
              ),
              const StepIndicator(currentStep: 1, totalSteps: 5),
              const SizedBox(height: 16),
              const Text(
                "Let's Set Up Your\nProfile",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.black87, height: 1.3),
              ),
              const SizedBox(height: 6),
              const Text(
                'Tell us a bit about yourself',
                style: TextStyle(fontSize: 14, color: primaryGreen),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: _isUploading ? null : _pickImage,
                child: Stack(
                  children: [
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        shape: BoxShape.circle,
                        image: _selectedImage != null
                            ? DecorationImage(
                          image: FileImage(_selectedImage!),
                          fit: BoxFit.cover,
                        )
                            : null,
                      ),
                      child: _selectedImage == null && !_isUploading
                          ? const Icon(Icons.person, size: 52, color: primaryGreen)
                          : null,
                    ),
                    if (_isUploading)
                      Positioned.fill(
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 2,
                      right: 2,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: primaryGreen,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: 2,
                          ),
                        ),
                        child: const Icon(Icons.camera_alt, color: Colors.white, size: 14),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Username',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black87),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _usernameController,
                        decoration: InputDecoration(
                          hintText: 'fitbite_user',
                          hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: primaryGreen),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Username is required';
                          }
                          if (value.length < 3) {
                            return 'Username must be at least 3 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 25),
                      const Text(
                        'Date of Birth',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black87),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        readOnly: true,
                        decoration: InputDecoration(
                          hintText: selectedDate == null
                              ? 'Select your date of birth'
                              : '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}',
                          hintStyle: TextStyle(
                            color: selectedDate == null ? Colors.grey : Colors.black87,
                            fontSize: 14,
                          ),
                          suffixIcon: const Icon(Icons.calendar_today_outlined, color: Colors.grey, size: 20),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                          ),
                        ),
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: DateTime(1995, 3, 12),
                            firstDate: DateTime(1920),
                            lastDate: DateTime.now(),
                          );
                          if (date != null) setState(() => selectedDate = date);
                        },
                        validator: (value) {
                          if (selectedDate == null) {
                            return 'Date of birth is required';
                          }
                          if (selectedDate!.isAfter(DateTime.now())) {
                            return 'Date cannot be in the future';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 25),
                      const Text(
                        'Gender',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black87),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: _genderButton('Male')),
                          const SizedBox(width: 12),
                          Expanded(child: _genderButton('Female')),
                        ],
                      ),
                      const SizedBox(height: 50),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: CustomGradientButton(
                          text: 'Next',
                          onTap: () {
                            if (_validateAndSave()) {
                              context.read<ProfileCubit>().saveStep1Data(
                                username: _usernameController.text.trim(),
                                dob: selectedDate!,
                                gender: selectedGender,
                                avatarUrl: _avatarUrl,
                              );
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const ProfileSetup2Screen()),
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _genderButton(String label) {
    final isSelected = selectedGender == label;
    return GestureDetector(
      onTap: () => setState(() => selectedGender = label),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE8F5E9) : Colors.white,
          border: Border.all(color: isSelected ? primaryGreen : const Color(0xFFE0E0E0)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: isSelected ? primaryGreen : Colors.grey,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}

// ============= SCREEN 2 =============
class ProfileSetup2Screen extends StatefulWidget {
  const ProfileSetup2Screen({super.key});

  @override
  State<ProfileSetup2Screen> createState() => _ProfileSetup2ScreenState();
}

class _ProfileSetup2ScreenState extends State<ProfileSetup2Screen> {
  static const Color primaryGreen = Color(0xFF78B13F);
  String selectedGoal = 'Lose Weight';

  final List<Map<String, dynamic>> goals = [
    {'title': 'Lose Weight', 'subtitle': 'Burn fat & improve health', 'icon': Icons.directions_run},
    {'title': 'Build Muscle', 'subtitle': 'Increase strength & muscle mass', 'icon': Icons.directions_run},
    {'title': 'Maintain Weight', 'subtitle': 'Stay fit & maintain my weight', 'icon': Icons.self_improvement},
    {'title': 'Improve Health', 'subtitle': 'Boost energy & feel better', 'icon': Icons.favorite_border},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.arrow_back, color: Colors.black87, size: 24),
                  ),
                ),
              ),
              const StepIndicator(currentStep: 2, totalSteps: 5),
              const SizedBox(height: 28),
              const Text(
                'Your Goals',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.black87),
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
                          onTap: () => setState(() => selectedGoal = goal['title']),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFF0FAF0) : Colors.white,
                              border: Border.all(
                                color: isSelected ? primaryGreen : const Color(0xFFE0E0E0),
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
                                    color: isSelected ? const Color(0xFFE8F5E9) : const Color(0xFFF5F5F5),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(goal['icon'] as IconData, color: isSelected ? primaryGreen : Colors.grey, size: 24),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(goal['title'] as String, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: isSelected ? Colors.black87 : Colors.black87)),
                                      const SizedBox(height: 2),
                                      Text(goal['subtitle'] as String, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: isSelected ? primaryGreen : const Color(0xFFE0E0E0), width: 2),
                                    color: isSelected ? primaryGreen : Colors.white,
                                  ),
                                  child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 14) : null,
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
                            context.read<ProfileCubit>().saveStep2Data(goal: selectedGoal);
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const ProfileSetup3Screen()),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please select a goal')),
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
    );
  }
}

// ============= SCREEN 3 =============
class ProfileSetup3Screen extends StatefulWidget {
  const ProfileSetup3Screen({super.key});

  @override
  State<ProfileSetup3Screen> createState() => _ProfileSetup3ScreenState();
}

class _ProfileSetup3ScreenState extends State<ProfileSetup3Screen> {
  static const Color primaryGreen = Color(0xFF78B13F);

  double height = 175;
  double weight = 70;
  String heightUnit = 'cm';
  String weightUnit = 'kg';
  int activityLevel = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.arrow_back, color: Colors.black87, size: 24),
                  ),
                ),
              ),
              const StepIndicator(currentStep: 3, totalSteps: 5),
              const SizedBox(height: 24),
              const Text(
                'Your Body Details',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 6),
              const Text(
                'This helps us personalize your plan',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 30),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RulerMeasurement(
                      icon: Icons.height,
                      label: 'Height',
                      initialValue: height,
                      min: 100,
                      max: 220,
                      units: const ['cm', 'ft'],
                      selectedUnit: heightUnit,
                      onValueChanged: (v) => setState(() => height = v),
                      onUnitChanged: (u) => setState(() => heightUnit = u),
                    ),
                    const SizedBox(height: 40),
                    RulerMeasurement(
                      icon: Icons.monitor_weight_outlined,
                      label: 'Weight',
                      initialValue: weight,
                      min: 30,
                      max: 200,
                      units: const ['kg', 'lb'],
                      selectedUnit: weightUnit,
                      onValueChanged: (v) => setState(() => weight = v),
                      onUnitChanged: (u) => setState(() => weightUnit = u),
                    ),
                    const SizedBox(height: 40),
                    ActivityLevel(
                      initialLevel: activityLevel,
                      onLevelChanged: (index) {
                        setState(() => activityLevel = index);
                      },
                    ),
                    const SizedBox(height: 40),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: CustomGradientButton(
                        text: 'Next',
                        onTap: () {
                          if (height < 100 || height > 220) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter a valid height (100-220 cm)')),
                            );
                            return;
                          }
                          if (weight < 30 || weight > 200) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter a valid weight (30-200 kg)')),
                            );
                            return;
                          }
                          context.read<ProfileCubit>().saveStep3Data(
                            height: height,
                            weight: weight,
                            activityLevel: activityLevel,
                          );
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const ProfileSetup4Screen()),
                          );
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
    );
  }
}

// ============= SCREEN 4 =============
class ProfileSetup4Screen extends StatefulWidget {
  const ProfileSetup4Screen({super.key});

  @override
  State<ProfileSetup4Screen> createState() => _ProfileSetup4ScreenState();
}

class _ProfileSetup4ScreenState extends State<ProfileSetup4Screen> {
  static const Color primaryGreen = Color(0xFF78B13F);

  double waistline = 90;
  double targetWeight = 75;
  String waistUnit = 'cm';
  String weightUnit = 'kg';

  List<String> selectedAllergyIds = [];
  List<String> selectedAllergyNames = ['Nuts', 'Dairy', 'Gluten'];

  void _convertNamesToIds() {
    selectedAllergyIds = selectedAllergyNames
        .map((name) => AllergyService.getAllergyIdByName(name))
        .where((id) => id != null)
        .cast<String>()
        .toList();
  }

  void _openAllergiesSheet() async {
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AllergiesSheet(
        selectedAllergies: selectedAllergyNames,
      ),
    );
    if (result != null) {
      setState(() {
        selectedAllergyNames = result;
        _convertNamesToIds();
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _convertNamesToIds();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.arrow_back, color: Colors.black87, size: 24),
                  ),
                ),
              ),
              const StepIndicator(currentStep: 4, totalSteps: 5),
              const SizedBox(height: 24),
              const Text(
                'Your Preferences',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 6),
              const Text(
                'Help us personalize your experience',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RulerMeasurement(
                      icon: Icons.straighten,
                      label: 'Waistline',
                      initialValue: waistline,
                      min: 30,
                      max: 200,
                      units: const ['cm', 'ft'],
                      selectedUnit: waistUnit,
                      onValueChanged: (v) => setState(() => waistline = v),
                      onUnitChanged: (u) => setState(() => waistUnit = u),
                    ),
                    const SizedBox(height: 40),
                    RulerMeasurement(
                      icon: Icons.track_changes,
                      label: 'Target Weight',
                      initialValue: targetWeight,
                      min: 30,
                      max: 300,
                      units: const ['kg', 'lb'],
                      selectedUnit: weightUnit,
                      onValueChanged: (v) => setState(() => targetWeight = v),
                      onUnitChanged: (u) => setState(() => weightUnit = u),
                    ),
                    const SizedBox(height: 50),
                    Row(
                      children: [
                        const Icon(Icons.ac_unit, color: primaryGreen, size: 22),
                        const SizedBox(width: 6),
                        const Text(
                          'Allergies & Intolerances',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Select all that apply',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ...selectedAllergyNames.map((allergy) => _allergyChip(allergy, removable: true)),
                        GestureDetector(
                          onTap: _openAllergiesSheet,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              border: Border.all(color: const Color(0xFFE0E0E0)),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Text('Add', style: TextStyle(fontSize: 13, color: Colors.grey)),
                                SizedBox(width: 4),
                                Icon(Icons.add, color: Colors.grey, size: 16),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 40),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: CustomGradientButton(
                        text: 'Next',
                        onTap: () {
                          if (waistline < 30 || waistline > 200) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter a valid waistline (30-200 cm)')),
                            );
                            return;
                          }
                          if (targetWeight < 30 || targetWeight > 300) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter a valid target weight (30-300 kg)')),
                            );
                            return;
                          }
                          context.read<ProfileCubit>().saveStep4Data(
                            waistline: waistline,
                            targetWeight: targetWeight,
                            allergyIds: selectedAllergyIds,
                          );
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const ProfileSetup5Screen()),
                          );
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
    );
  }

  Widget _allergyChip(String label, {bool removable = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: Colors.black87)),
          if (removable) ...[
            const SizedBox(width: 4),
            GestureDetector(
              onTap: () {
                setState(() {
                  selectedAllergyNames.remove(label);
                  _convertNamesToIds();
                });
              },
              child: const Icon(Icons.close, size: 14, color: Colors.grey),
            ),
          ]
        ],
      ),
    );
  }
}

// ============= SCREEN 5 =============
class ProfileSetup5Screen extends StatefulWidget {
  const ProfileSetup5Screen({super.key});

  @override
  State<ProfileSetup5Screen> createState() => _ProfileSetup5ScreenState();
}

class _ProfileSetup5ScreenState extends State<ProfileSetup5Screen> {
  static const Color primaryGreen = Color(0xFF78B13F);

  String selectedDiet = 'Mediterranean';
  String selectedSkill = 'Intermediate';

  final List<Map<String, dynamic>> diets = [
    {'title': 'Mediterranean', 'subtitle': 'Whole foods, plant-based, healthy fats...', 'icon': Icons.eco},
    {'title': 'Balanced', 'subtitle': 'Moderate macros, all food groups', 'icon': Icons.balance},
    {'title': 'Vegan', 'subtitle': 'Plant-based only, no animal products', 'icon': Icons.grass},
    {'title': 'Pescatarian', 'subtitle': 'Vegetarian + fish & seafood', 'icon': Icons.set_meal},
    {'title': 'Keto', 'subtitle': 'High fat, very low carb diet', 'icon': Icons.local_fire_department},
  ];

  final List<String> skills = ['Beginner', 'Intermediate', 'Advanced'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.arrow_back, color: Colors.black87, size: 24),
                  ),
                ),
              ),
              const StepIndicator(currentStep: 5, totalSteps: 5),
              const SizedBox(height: 24),
              const Text(
                'Almost there!',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.black87),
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
                    Row(
                      children: const [
                        Icon(Icons.restaurant_menu, color: Color(0xFF5CB85C), size: 22),
                        SizedBox(width: 6),
                        Text('Diet Preference', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...diets.map((diet) {
                      final isSelected = selectedDiet == diet['title'];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GestureDetector(
                          onTap: () => setState(() => selectedDiet = diet['title'] as String),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFF0FAF0) : Colors.white,
                              border: Border.all(color: isSelected ? primaryGreen : const Color(0xFFE0E0E0), width: isSelected ? 1.5 : 1),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                Icon(diet['icon'] as IconData, color: isSelected ? primaryGreen : Colors.grey, size: 22),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(diet['title'] as String, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: isSelected ? Colors.black87 : Colors.black87)),
                                      if (isSelected) ...[
                                        const SizedBox(height: 2),
                                        Text(diet['subtitle'] as String, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                      ],
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: isSelected ? primaryGreen : const Color(0xFFE0E0E0), width: 2),
                                    color: isSelected ? primaryGreen : Colors.white,
                                  ),
                                  child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 14) : null,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                    const SizedBox(height: 8),
                    Row(
                      children: const [
                        Icon(Icons.restaurant, color: Color(0xFF5CB85C), size: 22),
                        SizedBox(width: 6),
                        Text('Cooking Skill', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: skills.map((skill) {
                        final isSelected = selectedSkill == skill;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => selectedSkill = skill),
                            child: Container(
                              margin: EdgeInsets.only(right: skill != skills.last ? 10 : 0),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                color: isSelected ? const Color(0xFFF0FAF0) : Colors.white,
                                border: Border.all(color: isSelected ? primaryGreen : const Color(0xFFE0E0E0), width: isSelected ? 1.5 : 1),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                children: [
                                  Icon(Icons.restaurant, color: isSelected ? primaryGreen : Colors.grey, size: 24),
                                  const SizedBox(height: 6),
                                  Text(skill, style: TextStyle(fontSize: 12, color: isSelected ? primaryGreen : Colors.grey, fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal)),
                                  if (isSelected) ...[
                                    const SizedBox(height: 4),
                                    Container(width: 20, height: 20, decoration: const BoxDecoration(color: primaryGreen, shape: BoxShape.circle), child: const Icon(Icons.check, color: Colors.white, size: 12)),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 40),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: CustomGradientButton(
                        text: 'Next',
                        onTap: () {
                          if (selectedDiet.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please select a diet preference')),
                            );
                            return;
                          }
                          if (selectedSkill.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please select your cooking skill')),
                            );
                            return;
                          }
                          context.read<ProfileCubit>().saveStep5Data(
                            diet: selectedDiet,
                            cookingSkill: selectedSkill,
                          );
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const ReviewDetailsScreen()),
                          );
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
    );
  }
}

// ============= REVIEW SCREEN (معدل - يروح للـ Home) =============
class ReviewDetailsScreen extends StatelessWidget {
  const ReviewDetailsScreen({super.key});

  static const Color primaryGreen = Color(0xFF78B13F);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: BlocConsumer<ProfileCubit, ProfileState>(
        listener: (context, state) {
          if (state is ProfileSetupSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: primaryGreen),
            );
            // ✅ التعديل: روح للـ Home مباشرة
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const HomeScreen()),
            );
          } else if (state is ProfileSetupError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.error), backgroundColor: Colors.red),
            );
          } else if (state is AllergyAddError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Failed to add ${state.allergyName}: ${state.error}'),
                backgroundColor: Colors.red,
              ),
            );
          } else if (state is AllergyAddedSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Added ${state.allergyName} successfully'),
                backgroundColor: primaryGreen,
              ),
            );
          }
        },
        builder: (context, state) {
          final cubit = context.read<ProfileCubit>();

          final details = [
            {'icon': 'person', 'label': 'Username', 'value': cubit.username},
            {'icon': 'calendar', 'label': 'Date of Birth', 'value': cubit.formattedDateOfBirth},
            {'icon': 'gender', 'label': 'Gender', 'value': cubit.gender},
            {'icon': 'goals', 'label': 'Your goals', 'value': cubit.goal},
            {'icon': 'height', 'label': 'Height', 'value': cubit.heightWithUnit},
            {'icon': 'weight', 'label': 'Weight', 'value': cubit.weightWithUnit},
            {'icon': 'waist', 'label': 'Waistline', 'value': cubit.waistlineWithUnit},
            {'icon': 'target', 'label': 'Target Weight', 'value': cubit.targetWeightWithUnit},
            {'icon': 'activity', 'label': 'Activity Level', 'value': cubit.activityLevelName},
            {'icon': 'allergy', 'label': 'Allergies', 'value': cubit.getAllergiesNames()},
            {'icon': 'diet', 'label': 'Diet Preference', 'value': cubit.diet},
            {'icon': 'skill', 'label': 'Cooking Skill', 'value': cubit.cookingSkill},
          ];

          return SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: const Icon(Icons.arrow_back, color: Colors.black87, size: 24),
                        ),
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text('Review Your Details', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87)),
                              SizedBox(height: 6),
                              Text('Please review your information\nbefore we create your plan.', style: TextStyle(fontSize: 13, color: Colors.grey, height: 1.4)),
                            ],
                          ),
                        ),
                        Container(
                          width: 70,
                          height: 70,
                          decoration: BoxDecoration(color: const Color(0xFFF0FAF0), borderRadius: BorderRadius.circular(16)),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              const Icon(Icons.assignment_outlined, color: primaryGreen, size: 40),
                              Positioned(
                                bottom: 8,
                                right: 8,
                                child: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: const BoxDecoration(color: primaryGreen, shape: BoxShape.circle),
                                  child: const Icon(Icons.check, color: Colors.white, size: 14),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    ...details.map((item) => _buildDetailRow(
                      icon: _getIcon(item['icon']!),
                      label: item['label']!,
                      value: item['value']!,
                    )),
                    const SizedBox(height: 40),
                    if (state is ProfileSubmitting)
                      const Center(child: CircularProgressIndicator())
                    else
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFFB8F568), Color(0xFF72AA12)]),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(30),
                              onTap: () => cubit.submitProfile(context),
                              child: const Center(child: Text('Looks Good', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white))),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.refresh, size: 14, color: Colors.grey),
                        SizedBox(width: 4),
                        Text('You can always update this later in settings', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  IconData _getIcon(String key) {
    switch (key) {
      case 'person': return Icons.person_outline;
      case 'calendar': return Icons.cake_outlined;
      case 'gender': return Icons.wc_outlined;
      case 'goals': return Icons.flag_outlined;
      case 'height': return Icons.height;
      case 'weight': return Icons.monitor_weight_outlined;
      case 'waist': return Icons.straighten;
      case 'target': return Icons.track_changes;
      case 'activity': return Icons.bolt_outlined;
      case 'allergy': return Icons.ac_unit;
      case 'diet': return Icons.restaurant_menu;
      case 'skill': return Icons.restaurant;
      default: return Icons.info_outline;
    }
  }

  Widget _buildDetailRow({required IconData icon, required String label, required String value}) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Icon(icon, color: primaryGreen, size: 20),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: const TextStyle(fontSize: 14, color: Colors.black54))),
              Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black87)),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: Colors.grey, size: 18),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFFF0F0F0)),
      ],
    );
  }
}