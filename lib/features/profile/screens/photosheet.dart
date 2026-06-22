// lib/features/profile/widgets/change_profile_photo_sheet.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';


import 'package:cached_network_image/cached_network_image.dart';

class ChangeProfilePhotoSheet extends StatefulWidget {
  final String? currentImageUrl;

  const ChangeProfilePhotoSheet({
    super.key,
    this.currentImageUrl,
  });

  @override
  State<ChangeProfilePhotoSheet> createState() =>
      _ChangeProfilePhotoSheetState();
}

class _ChangeProfilePhotoSheetState extends State<ChangeProfilePhotoSheet> {
  String? _selectedImagePath;

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: source,
      maxWidth: 500,
      maxHeight: 500,
      imageQuality: 80,
    );

    if (image != null) {
      setState(() {
        _selectedImagePath = image.path;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.close, size: 22, color: Color(0xFF9E9E9E)),
              ),
            ],
          ),
          const Text(
            'Change Profile Photo',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F3A20),
            ),
          ),
          const SizedBox(height: 24),
          _buildAvatarPreview(),
          const SizedBox(height: 24),
          _buildSheetOption(
            icon: Icons.camera_alt_outlined,
            title: 'Take Photo',
            textColor: const Color(0xFF1A1A1A),
            iconColor: const Color(0xFF7CB342),
            onTap: () async {
              await _pickImage(ImageSource.camera);
              if (_selectedImagePath != null) {
                Navigator.pop(context, _selectedImagePath);
              }
            },
          ),
          const SizedBox(height: 12),
          _buildSheetOption(
            icon: Icons.image_outlined,
            title: 'Choose from Gallery',
            textColor: const Color(0xFF1A1A1A),
            iconColor: const Color(0xFF7CB342),
            onTap: () async {
              await _pickImage(ImageSource.gallery);
              if (_selectedImagePath != null) {
                Navigator.pop(context, _selectedImagePath);
              }
            },
          ),
          if (widget.currentImageUrl != null) ...[
            const SizedBox(height: 12),
            _buildSheetOption(
              icon: Icons.delete_outline,
              title: 'Remove Photo',
              textColor: const Color(0xFFFF5252),
              iconColor: const Color(0xFFFF5252),
              onTap: () => Navigator.pop(context, 'remove'),
            ),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildSheetOption({
    required IconData icon,
    required String title,
    required Color textColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0E0E0), width: 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(icon, size: 22, color: iconColor),
              const SizedBox(width: 16),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarPreview() {
    final imageToShow = _selectedImagePath ?? widget.currentImageUrl;

    return Container(
      width: 120,
      height: 120,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFF7CB342),
      ),
      child: Padding(
        padding: const EdgeInsets.all(2.5),
        child: Container(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
          ),
          child: Padding(
            padding: const EdgeInsets.all(5.0),
            child: CircleAvatar(
              backgroundColor: const Color(0xFFE0E0E0),
              child: imageToShow == null
                  ? const Icon(Icons.person, size: 65, color: Colors.white)
                  : null,
              backgroundImage: _getImageProvider(imageToShow),
            ),
          ),
        ),
      ),
    );
  }

  ImageProvider? _getImageProvider(String? path) {
    if (path == null) return null;

    if (path.startsWith('http')) {
      // ✅ errorListener بيقبل Object
      return CachedNetworkImageProvider(
        path,
        errorListener: (error) {
          debugPrint('❌ Failed to load image: $error');
        },
      );
    }

    return FileImage(File(path));
  }
}