// widgets/custom_text_field.dart
import 'package:flutter/material.dart';

import 'dart:io';



class CustomTextField extends StatelessWidget {
  final String label;
  final String hintText;
  final TextEditingController? controller;
  final bool readOnly;
  final VoidCallback? onTap;
  final String? Function(String?)? validator;
  final Widget? suffixIcon;
  final String? valueText;

  const CustomTextField({
    super.key,
    required this.label,
    required this.hintText,
    this.controller,
    this.readOnly = false,
    this.onTap,
    this.validator,
    this.suffixIcon,
    this.valueText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          readOnly: readOnly,
          onTap: onTap,
          validator: validator,
          decoration: InputDecoration(
            hintText: valueText ?? hintText,
            hintStyle: TextStyle(
              color: valueText != null ? Colors.black87 : Colors.grey,
              fontSize: 14,
            ),
            suffixIcon: suffixIcon,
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
              borderSide: const BorderSide(color: Color(0xFF78B13F)),
            ),
          ),
        ),
      ],
    );
  }
}

class CountryPickerWidget extends StatelessWidget {
  final String selectedCountryName;
  final String selectedCountryFlag;
  final String selectedTimeZone;
  final VoidCallback onTap;
  final Color primaryGreen;

  const CountryPickerWidget({
    super.key,
    required this.selectedCountryName,
    required this.selectedCountryFlag,
    required this.selectedTimeZone,
    required this.onTap,
    this.primaryGreen = const Color(0xFF78B13F),
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Country',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onTap,
          child: Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE0E0E0), width: 1),
            ),
            child: Row(
              children: [
                if (selectedCountryFlag.isNotEmpty) ...[
                  Text(selectedCountryFlag, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    selectedCountryName,
                    style: TextStyle(
                      fontSize: 15,
                      color: selectedCountryName == 'Select Country'
                          ? const Color(0xFFB5B5B5)
                          : Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(Icons.keyboard_arrow_down, size: 24, color: primaryGreen),
              ],
            ),
          ),
        ),
        if (selectedCountryName != 'Select Country') ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.access_time, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  '🕐 Timezone: $selectedTimeZone',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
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


class GenderSelector extends StatelessWidget {
  final String selectedGender;
  final ValueChanged<String> onGenderSelected;
  final Color primaryGreen;

  const GenderSelector({
    super.key,
    required this.selectedGender,
    required this.onGenderSelected,
    this.primaryGreen = const Color(0xFF78B13F),
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Gender',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _buildGenderButton('Male')),
            const SizedBox(width: 12),
            Expanded(child: _buildGenderButton('Female')),
          ],
        ),
      ],
    );
  }

  Widget _buildGenderButton(String label) {
    final isSelected = selectedGender == label;
    return GestureDetector(
      onTap: () => onGenderSelected(label),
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


class ProfileImagePicker extends StatelessWidget {
  final File? selectedImage;
  final bool isUploading;
  final VoidCallback onImageTap;
  final Color primaryGreen;

  const ProfileImagePicker({
    super.key,
    required this.selectedImage,
    required this.isUploading,
    required this.onImageTap,
    this.primaryGreen = const Color(0xFF78B13F),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isUploading ? null : onImageTap,
      child: Stack(
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              shape: BoxShape.circle,
              image: selectedImage != null
                  ? DecorationImage(
                image: FileImage(selectedImage!),
                fit: BoxFit.cover,
              )
                  : null,
            ),
            child: selectedImage == null && !isUploading
                ? Icon(Icons.person, size: 52, color: primaryGreen)
                : null,
          ),
          if (isUploading)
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
    );
  }
}
