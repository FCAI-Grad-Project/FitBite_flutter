import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../cubits/profile_cubit.dart';
import '../widgets/setup_common_widgets.dart';
import 'package:country_picker/country_picker.dart';
import 'package:country_to_timezone/country_to_timezone.dart';
import 'avatar_sheet.dart';
import 'setup_goals_screen.dart';
import '../widgets/personal_form_widgets.dart';

class SetupPersonalScreen extends StatefulWidget {
  const SetupPersonalScreen({super.key});

  @override
  State<SetupPersonalScreen> createState() => _SetupPersonalScreenState();
}

class _SetupPersonalScreenState extends State<SetupPersonalScreen> {
  static const Color primaryGreen = Color(0xFF8BC53F);

  final TextEditingController _usernameController = TextEditingController();
  String selectedGender = '';
  DateTime? selectedDate;
  File? _selectedImage;
  final _formKey = GlobalKey<FormState>();
  bool _isUploading = false;

  String _selectedCountryName = 'Select Country';
  String _selectedCountryFlag = '';
  String _selectedTimeZone = 'UTC';

  void _openCountryPicker() {
    showCountryPicker(
      context: context,
      showPhoneCode: false,
      onSelect: (Country country) {
        setState(() {
          _selectedCountryName = country.name;
          _selectedCountryFlag = country.flagEmoji;
          try {
            final timeZone = CountryToTimezone.convert(country.countryCode);
            _selectedTimeZone = timeZone ?? 'UTC';
          } catch (e) {
            _selectedTimeZone = 'UTC';
          }
        });
      },
      countryListTheme: CountryListThemeData(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        inputDecoration: InputDecoration(
          hintText: 'Search country...',
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: primaryGreen),
          ),
        ),
      ),
    );
  }

  Future<void> _handleImageSelection() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          ChangeProfilePhotoSheet(currentLocalImagePath: _selectedImage?.path),
    );

    if (result == null) return;

    if (result == 'remove') {
      setState(() => _selectedImage = null);
      return;
    }

    ImageSource source;
    if (result == 'dummy_path_camera') {
      source = ImageSource.camera;
    } else if (result == 'dummy_path_gallery') {
      source = ImageSource.gallery;
    } else {
      return;
    }

    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );

    if (pickedFile != null) {
      setState(() => _isUploading = true);
      try {
        setState(() => _selectedImage = File(pickedFile.path));

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Image selected successfully!')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to process image: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isUploading = false);
      }
    }
  }

  bool _validateAndSave() {
    if (!_formKey.currentState!.validate()) return false;

    if (_selectedCountryName == 'Select Country') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your country')),
      );
      return false;
    }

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

  void _goToNextStep() {
    if (_validateAndSave()) {
      context.read<ProfileCubit>().saveStep1Data(
        username: _usernameController.text.trim(),
        dob: selectedDate!,
        gender: selectedGender,
        avatarFile: _selectedImage,
        timeZone: _selectedTimeZone,
        country: _selectedCountryName,
      );

      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SetupGoalsScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            // Back Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () => Navigator.maybePop(context),
                  child: const Icon(
                    Icons.arrow_back,
                    color: Colors.black87,
                    size: 24,
                  ),
                ),
              ),
            ),

            // Step Indicator (static header, stays visible while the form below scrolls)
            const StepIndicator(currentStep: 1, totalSteps: 5),
            const SizedBox(height: 16),

            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Header
                    const Text(
                      "Let's Set Up Your\nProfile",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tell us a bit about yourself',
                      style: TextStyle(fontSize: 14, color: primaryGreen),
                    ),
                    const SizedBox(height: 20),

                    // Profile Image Picker
                    ProfileImagePicker(
                      selectedImage: _selectedImage,
                      isUploading: _isUploading,
                      onImageTap: _handleImageSelection,
                      primaryGreen: primaryGreen,
                    ),
                    const SizedBox(height: 40),

                    // Form Fields
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Username Field
                            CustomTextField(
                              label: 'Username',
                              hintText: 'fitbite_user',
                              controller: _usernameController,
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

                            // Date of Birth Field
                            CustomTextField(
                              label: 'Date of Birth',
                              hintText: 'Select your date of birth',
                              readOnly: true,
                              valueText: selectedDate == null
                                  ? null
                                  : '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}',
                              suffixIcon: const Icon(
                                Icons.calendar_today_outlined,
                                color: Colors.grey,
                                size: 20,
                              ),
                              onTap: () async {
                                final now = DateTime.now();
                                final maxDate = DateTime(
                                  now.year - 15,
                                  now.month,
                                  now.day,
                                );
                                final minDate = DateTime(
                                  now.year - 120,
                                  now.month,
                                  now.day,
                                );
                                final date = await showDatePicker(
                                  context: context,
                                  initialDate: DateTime(1995, 3, 12),
                                  firstDate: minDate,
                                  lastDate: maxDate,
                                );
                                if (date != null)
                                  setState(() => selectedDate = date);
                              },
                              validator: (value) {
                                if (selectedDate == null) {
                                  return 'Date of birth is required';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 25),

                            // Country Picker
                            CountryPickerWidget(
                              selectedCountryName: _selectedCountryName,
                              selectedCountryFlag: _selectedCountryFlag,
                              selectedTimeZone: _selectedTimeZone,
                              onTap: _openCountryPicker,
                              primaryGreen: primaryGreen,
                            ),
                            const SizedBox(height: 25),

                            // Gender Selector
                            GenderSelector(
                              selectedGender: selectedGender,
                              onGenderSelected: (gender) =>
                                  setState(() => selectedGender = gender),
                              primaryGreen: primaryGreen,
                            ),
                            const SizedBox(height: 50),

                            // Next Button
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: CustomGradientButton(
                                text: 'Next',
                                onTap: _goToNextStep,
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
          ],
        ),
      ),
    );
  }
}
