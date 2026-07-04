import 'dart:ui';
import 'package:flutter/material.dart';
import '../../features/Log/screens/logFood.dart';
import '../../features/scan/screens/scan_food_screen.dart';

/// Shared "+" button behavior for [CustomBottomNav]: toggles a blurred
/// overlay with "Food log" / "Scan food" options, matching the Home screen.
///
/// Mix this into any State that renders a [CustomBottomNav] so the
/// add-button menu is identical across pages. Wrap the Scaffold's body in a
/// Stack with `Positioned.fill(child: buildScanMenuOverlay())` on top, and
/// wire `onAddTap: toggleScanMenu, isMenuOpen: isScanMenuOpen` on the nav bar.
mixin ScanMenuMixin<T extends StatefulWidget> on State<T> {
  bool isScanMenuOpen = false;

  void toggleScanMenu() => setState(() => isScanMenuOpen = !isScanMenuOpen);

  void closeScanMenu() {
    if (isScanMenuOpen) setState(() => isScanMenuOpen = false);
  }

  void onFoodLogTap() {
    closeScanMenu();
    final hour = DateTime.now().hour;
    final String label;
    final String emoji;
    if (hour >= 5 && hour < 11) {
      label = 'Breakfast'; emoji = '🌅';
    } else if (hour >= 11 && hour < 16) {
      label = 'Lunch'; emoji = '☀️';
    } else if (hour >= 16 && hour < 21) {
      label = 'Dinner'; emoji = '🌙';
    } else {
      label = 'Snacks'; emoji = '🍎';
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FoodLogScreen(
          mealTitle: label,
          mealEmoji: emoji,
          logDate: DateTime.now(),
          items: const [],
          onScanCamera: onScanFoodTap,
        ),
      ),
    );
  }

  Future<void> onScanFoodTap() async {
    closeScanMenu();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScanFoodScreen()),
    );
  }

  Widget buildScanMenuOverlay() {
    return IgnorePointer(
      ignoring: !isScanMenuOpen,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
        opacity: isScanMenuOpen ? 1 : 0,
        child: GestureDetector(
          onTap: closeScanMenu,
          behavior: HitTestBehavior.opaque,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              color: Colors.black.withValues(alpha: 0.18),
              alignment: Alignment.bottomCenter,
              padding: const EdgeInsets.only(bottom: 130),
              child: AnimatedScale(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutBack,
                scale: isScanMenuOpen ? 1 : 0.85,
                child: GestureDetector(
                  onTap: () {},
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        Expanded(
                          child: _scanMenuOption(
                            icon: Icons.restaurant_menu_rounded,
                            iconColor: const Color(0xFF4A90D9),
                            iconBg: const Color(0xFFE3F0FB),
                            label: 'Food log',
                            onTap: onFoodLogTap,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _scanMenuOption(
                            icon: Icons.camera_alt_rounded,
                            iconColor: const Color(0xFF2BB6C4),
                            iconBg: const Color(0xFFDCF6F4),
                            label: 'Scan food',
                            onTap: onScanFoodTap,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _scanMenuOption({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: 30),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1B1B1B)),
            ),
          ],
        ),
      ),
    );
  }
}
