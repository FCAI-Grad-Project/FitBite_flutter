import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'water_settings_screen.dart';

class WaterScreen extends StatefulWidget {
  final int initialWaterMl;
  final int cupSizeMl;
  final int goalMl;
  final void Function(int waterMl, int cupSizeMl, int goalMl) onChanged;
  final Future<int?> Function(int amount)? onAddToBackend;
  final Future<int?> Function(int amount)? onRemoveFromBackend;

  const WaterScreen({
    super.key,
    required this.initialWaterMl,
    required this.cupSizeMl,
    required this.goalMl,
    required this.onChanged,
    this.onAddToBackend,
    this.onRemoveFromBackend,
  });

  @override
  State<WaterScreen> createState() => _WaterScreenState();
}

class _WaterScreenState extends State<WaterScreen> {
  late int _waterMl;
  late int _cupSizeMl;
  late int _goalMl;

  static const _blue = Color(0xFF1A7AC4);
  static const _lightBlue = Color(0xFFE3F2FD);

  @override
  void initState() {
    super.initState();
    _waterMl = widget.initialWaterMl;
    _cupSizeMl = widget.cupSizeMl;
    _goalMl = widget.goalMl;
  }

  Future<void> _addCup() async {
    setState(() => _waterMl += _cupSizeMl); // optimistic
    final newTotal = await widget.onAddToBackend?.call(_cupSizeMl);
    if (mounted) {
      setState(() => _waterMl = newTotal ?? _waterMl);
      widget.onChanged(_waterMl, _cupSizeMl, _goalMl);
    }
  }

  // Right button: add a custom portion
  void _showAddCustomDialog() async {
    final ctrl = TextEditingController();
    final amount = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Custom Portion',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Amount',
            border: OutlineInputBorder(),
            suffixText: 'ml',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.grey))),
          TextButton(
            onPressed: () {
              final v = int.tryParse(ctrl.text);
              if (v != null && v > 0) Navigator.pop(ctx, v);
            },
            child: const Text('Add',
                style: TextStyle(fontWeight: FontWeight.w700, color: _blue)),
          ),
        ],
      ),
    );
    if (amount != null && mounted) {
      setState(() => _waterMl += amount); // optimistic
      final newTotal = await widget.onAddToBackend?.call(amount);
      if (mounted) {
        setState(() => _waterMl = newTotal ?? _waterMl);
        widget.onChanged(_waterMl, _cupSizeMl, _goalMl);
      }
    }
  }

  // Remove a portion (delete by mistake)
  void _showRemoveDialog() async {
    final ctrl = TextEditingController(text: _cupSizeMl.toString());
    final amount = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Remove Water',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Amount to remove',
            border: OutlineInputBorder(),
            suffixText: 'ml',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.grey))),
          TextButton(
            onPressed: () {
              final v = int.tryParse(ctrl.text);
              if (v != null && v > 0) Navigator.pop(ctx, v);
            },
            child: const Text('Remove',
                style: TextStyle(fontWeight: FontWeight.w700, color: Colors.red)),
          ),
        ],
      ),
    );
    if (amount != null && mounted) {
      setState(() => _waterMl = (_waterMl - amount).clamp(0, 999999)); // optimistic
      final newTotal = await widget.onRemoveFromBackend?.call(amount);
      if (mounted) {
        setState(() => _waterMl = newTotal ?? _waterMl);
        widget.onChanged(_waterMl, _cupSizeMl, _goalMl);
      }
    }
  }

  // Left button: open settings page
  void _openSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final notifEnabled = prefs.getBool('water_notif_enabled') ?? false;
    final daysJson = prefs.getString('water_notif_days');
    final notifDays = daysJson != null
        ? (jsonDecode(daysJson) as List).map((e) => e as bool).toList()
        : List.filled(7, true);
    final timeStr = prefs.getString('water_notif_time') ?? '10:30';
    final parts = timeStr.split(':');
    final notifTime = TimeOfDay(
        hour: int.parse(parts[0]), minute: int.parse(parts[1]));

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WaterSettingsScreen(
          initial: WaterSettings(
            goalMl: _goalMl,
            cupSizeMl: _cupSizeMl,
            notifEnabled: notifEnabled,
            notifDays: notifDays,
            notifTime: notifTime,
          ),
          onSaved: (s) {
            setState(() {
              _goalMl = s.goalMl;
              _cupSizeMl = s.cupSizeMl;
            });
            widget.onChanged(_waterMl, _cupSizeMl, _goalMl);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SizedBox(
              height: 220,
              width: double.infinity,
              child: CustomPaint(painter: _WaterWavePainter()),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(
                                color: Color(0xFFF2F2F2),
                                shape: BoxShape.circle),
                            child: const Icon(Icons.chevron_left,
                                color: Color(0xFF1A1A1A), size: 24),
                          ),
                        ),
                      ),
                      const Text('Water',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A1A1A))),
                    ],
                  ),
                ),
                const SizedBox(height: 48),
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: '$_waterMl',
                        style: const TextStyle(
                          fontSize: 68,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1A1A1A),
                          letterSpacing: -2,
                        ),
                      ),
                      const TextSpan(
                        text: ' ml',
                        style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1A1A)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Goal ${_goalMl}ml',
                  style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                      fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 64),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _actionBtn(Icons.settings_outlined, _openSettings),
                    const SizedBox(width: 36),
                    GestureDetector(
                      onTap: _addCup,
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          Image.asset(
                            'assets/images/water.png',
                            width: 88,
                            height: 106,
                          ),
                          Container(
                            width: 26,
                            height: 26,
                            decoration: const BoxDecoration(
                              color: _blue,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.add,
                                color: Colors.white, size: 17),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 36),
                    _actionBtn(Icons.edit_outlined, _showAddCustomDialog),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '${_cupSizeMl}ml',
                  style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                      fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: _showRemoveDialog,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0F0),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: const Color(0xFFFFCDD2), width: 1),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.remove_circle_outline,
                            size: 17, color: Colors.redAccent),
                        SizedBox(width: 6),
                        Text('Remove water',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.redAccent)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 50,
        height: 50,
        decoration:
            const BoxDecoration(color: _lightBlue, shape: BoxShape.circle),
        child: Icon(icon, color: _blue, size: 24),
      ),
    );
  }
}

class _WaterWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint1 = Paint()
      ..color = const Color(0xFFBBDEFB).withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;

    final path1 = Path()
      ..moveTo(0, size.height * 0.35)
      ..cubicTo(
        size.width * 0.2, size.height * 0.1,
        size.width * 0.45, size.height * 0.55,
        size.width * 0.65, size.height * 0.28,
      )
      ..cubicTo(
        size.width * 0.8, size.height * 0.08,
        size.width * 0.92, size.height * 0.42,
        size.width, size.height * 0.22,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path1, paint1);

    final paint2 = Paint()
      ..color = const Color(0xFF90CAF9).withValues(alpha: 0.38)
      ..style = PaintingStyle.fill;

    final path2 = Path()
      ..moveTo(0, size.height * 0.55)
      ..cubicTo(
        size.width * 0.25, size.height * 0.32,
        size.width * 0.5, size.height * 0.72,
        size.width * 0.68, size.height * 0.48,
      )
      ..cubicTo(
        size.width * 0.82, size.height * 0.3,
        size.width * 0.92, size.height * 0.65,
        size.width, size.height * 0.5,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path2, paint2);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
