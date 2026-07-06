import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class CustomBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final VoidCallback? onAddTap;
  final bool isMenuOpen;

  const CustomBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.onAddTap,
    this.isMenuOpen = false,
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
          // Floating pill card
          Positioned(
            bottom: _outerBottomPad + sysPad,
            left: 14,
            right: 14,
            height: _pillHeight,
            child: IgnorePointer(
              ignoring: isMenuOpen,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                opacity: isMenuOpen ? 0 : 1,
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
                    children: [
                      Expanded(
                        child: Center(
                          child: _navItem(
                            iconBuilder: (color) => Icon(Icons.home_rounded,
                                color: color, size: 24),
                            label: 'Dashboard',
                            index: 0,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: _navItem(
                            iconBuilder: (color) => SvgPicture.asset(
                              'assets/images/chef-hat-broken.svg',
                              width: 24,
                              height: 24,
                              colorFilter:
                                  ColorFilter.mode(color, BlendMode.srcIn),
                            ),
                            label: 'Recipes',
                            index: 1,
                          ),
                        ),
                      ),
                      const SizedBox(width: _btnSize),
                      Expanded(
                        child: Center(
                          child: _navItem(
                            iconBuilder: (color) => SvgPicture.asset(
                              'assets/images/calendar-meal-outline.svg',
                              width: 24,
                              height: 24,
                              colorFilter:
                                  ColorFilter.mode(color, BlendMode.srcIn),
                            ),
                            label: 'Meal Plan',
                            index: 2,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: _navItem(
                            iconBuilder: (color) => SvgPicture.asset(
                              'assets/images/chat_2_ai_line.svg',
                              width: 24,
                              height: 24,
                              colorFilter:
                                  ColorFilter.mode(color, BlendMode.srcIn),
                            ),
                            label: 'Chat',
                            index: 3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // "+" / camera / close button with #F3FFE4 ring border
          Positioned(
            top: 0,
            child: GestureDetector(
              onTap: onAddTap,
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
                child: _MorphingFabIcon(isOpen: isMenuOpen),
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

/// When closed: auto-cycles between + and camera icons every ~2.5 s.
/// When open: morphs to × (close icon).
class _MorphingFabIcon extends StatefulWidget {
  final bool isOpen;
  const _MorphingFabIcon({required this.isOpen});

  @override
  State<_MorphingFabIcon> createState() => _MorphingFabIconState();
}

class _MorphingFabIconState extends State<_MorphingFabIcon>
    with TickerProviderStateMixin {
  // Drives the + / camera → × morph when the menu opens/closes.
  late final AnimationController _openCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    value: widget.isOpen ? 1.0 : 0.0,
  );

  // Drives the idle + ↔ camera crossfade (0 = +, 1 = camera).
  late final AnimationController _cycleCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  Timer? _cycleTimer;
  bool _cameraShowing = false;

  @override
  void initState() {
    super.initState();
    if (!widget.isOpen) _startCycling();
  }

  void _startCycling() {
    _cycleTimer?.cancel();
    // Infer current icon from controller position so we resume seamlessly
    // after a menu close, rather than always snapping back to +.
    _cameraShowing = _cycleCtrl.value > 0.5;
    _cycleTimer = Timer.periodic(const Duration(milliseconds: 2500), (_) {
      if (!mounted || widget.isOpen) {
        _cycleTimer?.cancel();
        return;
      }
      _cameraShowing = !_cameraShowing;
      if (_cameraShowing) {
        _cycleCtrl.forward();
      } else {
        _cycleCtrl.reverse();
      }
    });
  }

  void _stopCycling() {
    _cycleTimer?.cancel();
    _cycleTimer = null;
  }

  @override
  void didUpdateWidget(covariant _MorphingFabIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isOpen == oldWidget.isOpen) return;
    if (widget.isOpen) {
      _stopCycling();
      _openCtrl.forward();
    } else {
      _openCtrl.reverse().then((_) {
        if (mounted && !widget.isOpen) _startCycling();
      });
    }
  }

  @override
  void dispose() {
    _stopCycling();
    _openCtrl.dispose();
    _cycleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_openCtrl, _cycleCtrl]),
      builder: (context, _) {
        final openT  = Curves.easeInOut.transform(_openCtrl.value);
        final cycleT = Curves.easeInOut.transform(_cycleCtrl.value);

        // The idle icons fade out together as × fades in.
        final idleScale  = 1.0 - openT;
        final addOpacity    = (idleScale * (1.0 - cycleT)).clamp(0.0, 1.0);
        final cameraOpacity = (idleScale * cycleT).clamp(0.0, 1.0);
        final closeOpacity  = openT.clamp(0.0, 1.0);

        // Subtle scale dip during the idle cycle crossfade.
        final cycleDip = openT > 0 ? 0.0 : math.sin(cycleT * math.pi) * 0.14;

        return Transform.rotate(
          angle: openT * math.pi / 2,
          child: Transform.scale(
            scale: 1.0 - cycleDip,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Opacity(
                  opacity: addOpacity,
                  child: const Icon(Icons.add, color: Colors.white, size: 28),
                ),
                Opacity(
                  opacity: cameraOpacity,
                  child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 26),
                ),
                Opacity(
                  opacity: closeOpacity,
                  child: const Icon(Icons.close_rounded, color: Colors.white, size: 26),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
