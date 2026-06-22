
import 'package:flutter/material.dart';
import 'dart:io';


class ChangeProfilePhotoSheet extends StatelessWidget {
  final String? currentLocalImagePath;
  const ChangeProfilePhotoSheet({super.key, required this.currentLocalImagePath});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [GestureDetector(onTap: () => Navigator.pop(context), child: const Icon(Icons.close, size: 22, color: Color(0xFF9E9E9E)))],
          ),
          const Text('Change Profile Photo', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF0F3A20))),
          const SizedBox(height: 24),
          _buildAvatarPreview(),
          const SizedBox(height: 24),
          _buildSheetOption(icon: Icons.camera_alt_outlined, title: 'Take Photo', textColor: const Color(0xFF1A1A1A), iconColor: const Color(0xFF7CB342), onTap: () => Navigator.pop(context, "dummy_path_camera")),
          const SizedBox(height: 12),
          _buildSheetOption(icon: Icons.image_outlined, title: 'Choose from Gallery', textColor: const Color(0xFF1A1A1A), iconColor: const Color(0xFF7CB342), onTap: () => Navigator.pop(context, "dummy_path_gallery")),
          const SizedBox(height: 12),
          _buildSheetOption(icon: Icons.delete_outline, title: 'Remove Photo', textColor: const Color(0xFFFF5252), iconColor: const Color(0xFFFF5252), onTap: () => Navigator.pop(context, 'remove')),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildSheetOption({required IconData icon, required String title, required Color textColor, required Color iconColor, required VoidCallback onTap}) {
    return Container(
      height: 56,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE0E0E0), width: 1)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [Icon(icon, size: 22, color: iconColor), const SizedBox(width: 16), Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textColor))]),
        ),
      ),
    );
  }

  Widget _buildAvatarPreview() {
    return Container(
      width: 120,
      height: 120,
      decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF7CB342)),
      child: Padding(
        padding: const EdgeInsets.all(2.5),
        child: Container(
          decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
          child: Padding(
            padding: const EdgeInsets.all(5.0),
            child: CircleAvatar(
              backgroundColor: const Color(0xFFE0E0E0),
              child: currentLocalImagePath == null ? const Icon(Icons.person, size: 65, color: Colors.white) : null,
              backgroundImage: currentLocalImagePath != null ? FileImage(File(currentLocalImagePath!)) : null,
            ),
          ),
        ),
      ),
    );
  }
}