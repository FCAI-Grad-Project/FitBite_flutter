import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../features/Log/screens/logFood.dart';
import '../../features/nutration/models/nutrition_model.dart';
import '../../features/nutration/services/photo_log_service.dart';

class AddFoodSheet {
  static const _mealDefs = [
    (MealType.breakfast, 'Breakfast', '🌅'),
    (MealType.lunch,     'Lunch',     '☀️'),
    (MealType.dinner,    'Dinner',    '🌙'),
    (MealType.snacks,    'Snacks',    '🍎'),
  ];

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE0E0E0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Log Food',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 8),
            ..._mealDefs.map((def) {
              final (type, label, emoji) = def;
              return ListTile(
                leading: Text(emoji, style: const TextStyle(fontSize: 22)),
                title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(ctx);
                  _navigateToFoodLog(context, type, label, emoji);
                },
              );
            }),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: Color(0xFF8BC53F), size: 26),
              title: const Text('Log with Photo', style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.pop(ctx);
                _openPhotoLog(context);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  static void _navigateToFoodLog(
    BuildContext context,
    MealType type,
    String label,
    String emoji,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FoodLogScreen(
          mealTitle: label,
          mealEmoji: emoji,
          logDate: DateTime.now(),
          items: const [],
        ),
      ),
    );
  }

  static Future<void> _openPhotoLog(BuildContext context) async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined, color: Color(0xFF8BC53F)),
            title: const Text('Take Photo', style: TextStyle(fontWeight: FontWeight.w600)),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined, color: Color(0xFF8BC53F)),
            title: const Text('Choose from Gallery', style: TextStyle(fontWeight: FontWeight.w600)),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
    if (source == null) return;
    final picked = await picker.pickImage(source: source, imageQuality: 80);
    if (picked == null) return;
    final ok = await PhotoLogService().uploadPhoto(DateTime.now(), File(picked.path));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? 'Photo logged!' : 'Failed to upload photo.'),
        backgroundColor: ok ? const Color(0xFF8BC53F) : Colors.red,
        duration: const Duration(seconds: 2),
      ));
    }
  }
}
