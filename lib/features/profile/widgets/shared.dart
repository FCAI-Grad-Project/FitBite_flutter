// lib/features/profile/widgets/profile_avatar.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/api_constants.dart';



class ProfileAvatar extends StatefulWidget {
  final String? imageUrl;
  final VoidCallback onEditTap;
  final VoidCallback? onViewTap;

  const ProfileAvatar({
    super.key,
    this.imageUrl,
    required this.onEditTap,
    this.onViewTap,
  });

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  bool _imageError = false;

  @override
  void didUpdateWidget(ProfileAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _imageError = false;
    }
  }

  ImageProvider? _getImageProvider() {
    if (widget.imageUrl == null) return null;
    if (widget.imageUrl!.startsWith('http')) {
      return CachedNetworkImageProvider(widget.imageUrl!, cacheKey: ApiConstants.imageCacheKey(widget.imageUrl!));
    }
    return FileImage(File(widget.imageUrl!));
  }

  @override
  Widget build(BuildContext context) {
    const brandGreen = Color(0xFF7CB342);
    final provider = _getImageProvider();
    final showImage = provider != null && !_imageError;

    return SizedBox(
      width: 145,
      height: 145,
      child: Stack(
        children: [
          GestureDetector(
            onTap: showImage ? widget.onViewTap : null,
            child: Container(
              width: 140,
              height: 140,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: brandGreen,
              ),
              child: Padding(
                padding: const EdgeInsets.all(3.0),
                child: Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(6.0),
                    child: CircleAvatar(
                      backgroundColor: const Color(0xFFE0E0E0),
                      backgroundImage: showImage ? provider : null,
                      onBackgroundImageError: showImage
                          ? (_, _) {
                              if (mounted) setState(() => _imageError = true);
                            }
                          : null,
                      child: !showImage
                          ? const Icon(Icons.person, size: 75, color: Colors.white)
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 8,
            right: 8,
            child: GestureDetector(
              onTap: widget.onEditTap,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: brandGreen,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(Icons.edit, size: 16, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}




class ProfileTabBar extends StatelessWidget {
  final String activeTab;
  final ValueChanged<String> onTabChanged;

  const ProfileTabBar({
    super.key,
    required this.activeTab,
    required this.onTabChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F5F6),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTabItem(
              title: 'Personal',
              icon: Icons.person_outline,
              activeIcon: Icons.person,
              isActive: activeTab == 'Personal',
            ),
          ),
          Expanded(
            child: _buildTabItem(
              title: 'Body',
              icon: Icons.swap_vert,
              activeIcon: Icons.swap_vert,
              isActive: activeTab == 'Body',
            ),
          ),
          Expanded(
            child: _buildTabItem(
              title: 'Goal',
              icon: Icons.track_changes,
              activeIcon: Icons.track_changes,
              isActive: activeTab == 'Goal',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem({
    required String title,
    required IconData icon,
    required IconData activeIcon,
    required bool isActive,
  }) {
    return GestureDetector(
      onTap: () => onTabChanged(title),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFFE8F5E9) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              size: 16,
              color: isActive ? const Color(0xFF7CB342) : const Color(0xFF9E9E9E),
            ),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                color: isActive ? const Color(0xFF7CB342) : const Color(0xFF9E9E9E),
              ),
            ),
          ],
        ),
      ),
    );
  }
}




class CustomGradientButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final bool isLoading;

  const CustomGradientButton({
    super.key,
    required this.text,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFB8F568),
            Color(0xFF72AA12),
          ],
        ),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: isLoading ? null : onTap,
          child: Center(
            child: isLoading
                ? const SizedBox(
              height: 24,
              width: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
                : Text(
              text,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}


class ProfileValidators {
  // ========== 👤 Personal Validators ==========

  static String? validateUsername(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Username is required';
    }
    if (value.trim().length < 3) {
      return 'Username must be at least 3 characters';
    }
    if (value.trim().length > 50) {
      return 'Username must be less than 50 characters';
    }
    return null;
  }

  static String? validateDateOfBirth(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Date of birth is required';
    }

    return null;
  }

  static String? validateGender(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Gender is required';
    }
    if (!['MALE', 'FEMALE'].contains(value.toUpperCase())) {
      return 'Please select a valid gender';
    }
    return null;
  }

  static String? validateCountry(String? value) {
    if (value == null || value.trim().isEmpty || value == 'Select Country') {
      return 'Country is required';
    }
    return null;
  }

  static String? validateAge(int? age) {
    if (age == null) {
      return 'Age is required';
    }
    if (age < 15) {
      return 'You must be at least 15 years old';
    }
    if (age > 120) {
      return 'Please enter a valid age';
    }
    return null;
  }

  // ========== 🏋️ Body Validators ==========

  static String? validateWeight(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Weight is required';
    }
    final weight = double.tryParse(value.trim());
    if (weight == null) {
      return 'Please enter a valid number';
    }
    if (weight < 30) {
      return 'Weight must be at least 30 kg';
    }
    if (weight > 200) {
      return 'Weight must be less than 200 kg';
    }
    return null;
  }

  static String? validateHeight(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Height is required';
    }
    final height = double.tryParse(value.trim());
    if (height == null) {
      return 'Please enter a valid number';
    }
    if (height < 100) {
      return 'Height must be at least 100 cm';
    }
    if (height > 220) {
      return 'Height must be less than 220 cm';
    }
    return null;
  }

  static String? validateWaist(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    final waist = double.tryParse(value.trim());
    if (waist == null) {
      return 'Please enter a valid number';
    }
    if (waist < 30) {
      return 'Waist must be at least 30 cm';
    }
    if (waist > 200) {
      return 'Waist must be less than 200 cm';
    }
    return null;
  }

  static String? validateActivityLevel(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Activity level is required';
    }
    final validLevels = ['SEDENTARY', 'LIGHTLY_ACTIVE', 'MODERATELY_ACTIVE', 'VERY_ACTIVE', 'EXTRA_ACTIVE'];
    if (!validLevels.contains(value.toUpperCase())) {
      return 'Please select a valid activity level';
    }
    return null;
  }

  static String? validateCookingSkill(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Cooking skill is required';
    }
    final validSkills = ['BEGINNER', 'INTERMEDIATE', 'ADVANCED'];
    if (!validSkills.contains(value.toUpperCase())) {
      return 'Please select a valid cooking skill';
    }
    return null;
  }

  // ========== 🎯 Goal Validators ==========

  static String? validateGoalType(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Primary goal is required';
    }
    final validGoals = ['LOSE_WEIGHT', 'MAINTAIN', 'GAIN_MUSCLE'];
    if (!validGoals.contains(value.toUpperCase())) {
      return 'Please select a valid goal';
    }
    return null;
  }

  static String? validateTargetWeight(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Target weight is required';
    }
    final targetWeight = double.tryParse(value.trim());
    if (targetWeight == null) {
      return 'Please enter a valid number';
    }
    if (targetWeight < 30) {
      return 'Target weight must be at least 30 kg';
    }
    if (targetWeight > 300) {
      return 'Target weight must be less than 300 kg';
    }
    return null;
  }

  static String? validateDietaryType(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Dietary preference is required';
    }
    final validDiets = ['MEDITERRANEAN', 'BALANCED', 'VEGAN', 'PESCATARIAN', 'KETO'];
    if (!validDiets.contains(value.toUpperCase())) {
      return 'Please select a valid dietary preference';
    }
    return null;
  }

  static String? validateProgressPace(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Progress pace is required';
    }
    final validPaces = ['RELAXED', 'BALANCED', 'AGGRESSIVE'];
    if (!validPaces.contains(value.toUpperCase())) {
      return 'Please select a valid progress pace';
    }
    return null;
  }
}