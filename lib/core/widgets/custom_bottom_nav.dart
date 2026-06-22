import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:app/features/progress/screens/progress_screen.dart';
class CustomBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final VoidCallback? onAddTap;

  const CustomBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.onAddTap,
  });

  static const kGreen = Color(0xFF78B13F);
  static const kInactive = Color(0xFF8A94A6);
  static const _kRing = Color(0xFFF3FFE4);

  static const double _btnSize = 54.0;
  static const double _pillHeight = 64.0;
  static const double _overlap = _btnSize / 2;
  static const double _outerBottomPad = 10.0;

  @override
  Widget build(BuildContext context) {
    final sysPad = MediaQuery.of(context).viewPadding.bottom;
    final totalHeight = _overlap + _pillHeight + _outerBottomPad + sysPad;
    return ColoredBox(
      color: Colors.white,
      child: SizedBox(
        height: totalHeight,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              bottom: _outerBottomPad + sysPad,
              left: 14,
              right: 14,
              height: _pillHeight,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(40),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.09),
                      blurRadius: 24,
                      spreadRadius: 0,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _navItem(
                      iconBuilder: (color) =>
                          Icon(Icons.home_rounded, color: color, size: 24),
                      label: 'Dashboard',
                      index: 0,
                    ),
                    _navItem(
                      iconBuilder: (color) => SvgPicture.asset(
                        'assets/images/chef-hat-broken.svg',
                        width: 24,
                        height: 24,
                        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                      ),
                      label: 'Recipes',
                      index: 1,
                    ),
                    const SizedBox(width: _btnSize),
                    _navItem(
                      iconBuilder: (color) => SvgPicture.asset(
                        'assets/images/calendar-meal-outline.svg',
                        width: 24,
                        height: 24,
                        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                      ),
                      label: 'Meal Plan',
                      index: 2,
                    ),
                    _navItem(
                      iconBuilder: (color) => SvgPicture.asset(
                        'assets/images/chat_2_ai_line.svg',
                        width: 24,
                        height: 24,
                        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                      ),
                      label: 'Chat',
                      index: 3,
                    ),
                  ],
                ),
              ),
            ),
            // "+" button — ينقل لـ ViewProgressPage
            Positioned(
              top: 0,
              child: GestureDetector(
                onTap: () {
                  if (onAddTap != null) {
                    onAddTap!();
                  } else if (context.mounted) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ViewProgressPage(),
                      ),
                    );
                  }
                },
                child: Container(
                  width: _btnSize,
                  height: _btnSize,
                  decoration: BoxDecoration(
                    color: kGreen,
                    shape: BoxShape.circle,
                    boxShadow: [
                      const BoxShadow(
                        color: _kRing,
                        blurRadius: 0,
                        spreadRadius: 3,
                      ),
                      BoxShadow(
                        color: kGreen.withValues(alpha: 0.35),
                        blurRadius: 14,
                        spreadRadius: 0,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 28),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navItem({
    required Widget Function(Color color) iconBuilder,
    required String label,
    required int index,
  }) {
    final active = currentIndex == index;
    final color = active ? kGreen : kInactive;
    return GestureDetector(
      onTap: () => onTap(index),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            iconBuilder(color),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}