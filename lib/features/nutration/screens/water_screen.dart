import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/user_settings_service.dart';
import 'water_settings_screen.dart';

class WaterScreen extends StatefulWidget {
  final DateTime date;
  final int initialWaterMl;
  final UserSettings settings;
  final void Function(int waterMl, UserSettings settings) onChanged;
  final Future<int?> Function(int amount)? onAddToBackend;
  final Future<int?> Function(int amount)? onRemoveFromBackend;

  const WaterScreen({
    super.key,
    required this.date,
    required this.initialWaterMl,
    required this.settings,
    required this.onChanged,
    this.onAddToBackend,
    this.onRemoveFromBackend,
  });

  @override
  State<WaterScreen> createState() => _WaterScreenState();
}

class _WaterScreenState extends State<WaterScreen>
    with SingleTickerProviderStateMixin {
  late int _waterMl;
  late UserSettings _settings;
  late final AnimationController _waveCtrl;

  static const _blue = Color(0xFF1A7AC4);
  static const _lightBlue = Color(0xFFE3F2FD);

  @override
  void initState() {
    super.initState();
    _waterMl = widget.initialWaterMl;
    _settings = widget.settings;
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  Future<void> _addCup() async {
    final cupMl = _settings.cupSizeMl;
    final before = _waterMl;
    setState(() => _waterMl += cupMl);
    final newTotal = await widget.onAddToBackend?.call(cupMl);
    if (mounted) {
      setState(() => _waterMl = newTotal ?? before);
      widget.onChanged(_waterMl, _settings);
    }
  }

  void _showAddCustomSheet() {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0E0E0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text('Add Custom Amount',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Amount in ml',
                  suffixText: 'ml',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _blue, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFDDDDDD)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Cancel',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF888888))),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      final v = int.tryParse(ctrl.text);
                      if (v != null && v > 0) {
                        Navigator.pop(ctx);
                        final before = _waterMl;
                        setState(() => _waterMl += v);
                        final newTotal = await widget.onAddToBackend?.call(v);
                        if (mounted) {
                          setState(() => _waterMl = newTotal ?? before);
                          widget.onChanged(_waterMl, _settings);
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _blue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Add',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  void _showRemoveSheet() {
    final ctrl = TextEditingController(text: _settings.cupSizeMl.toString());
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0E0E0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEBEE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.remove_circle_outline, color: Color(0xFFE53935), size: 24),
                ),
                const SizedBox(width: 12),
                const Text('Remove Water',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
              ]),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Amount to remove',
                  suffixText: 'ml',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE53935), width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFDDDDDD)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Cancel',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF888888))),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      final v = int.tryParse(ctrl.text);
                      if (v != null && v > 0) {
                        Navigator.pop(ctx);
                        final before = _waterMl;
                        setState(() => _waterMl = (_waterMl - v).clamp(0, 999999));
                        final newTotal = await widget.onRemoveFromBackend?.call(v);
                        if (mounted) {
                          setState(() => _waterMl = newTotal ?? before);
                          widget.onChanged(_waterMl, _settings);
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE53935),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Remove',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WaterSettingsScreen(
          initial: _settings,
          onSaved: (saved) {
            setState(() => _settings = saved);
            widget.onChanged(_waterMl, saved);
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
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _waveCtrl,
              builder: (_, _) => CustomPaint(
                painter: _WaveProgressPainter(
                  progress: (_settings.waterGoalMl > 0
                          ? _waterMl / _settings.waterGoalMl
                          : 0.0)
                      .clamp(0.0, 1.0),
                  phase: _waveCtrl.value,
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 36, height: 36,
                            decoration: const BoxDecoration(
                                color: Color(0xFFF2F2F2), shape: BoxShape.circle),
                            child: const Icon(Icons.chevron_left,
                                color: Color(0xFF1A1A1A), size: 24),
                          ),
                        ),
                      ),
                      const Text('Water',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
                      Align(
                        alignment: Alignment.centerRight,
                        child: GestureDetector(
                          onTap: _openSettings,
                          child: Container(
                            width: 36, height: 36,
                            decoration: const BoxDecoration(
                                color: Color(0xFFF2F2F2), shape: BoxShape.circle),
                            child: const Icon(Icons.settings_outlined,
                                color: Color(0xFF1A1A1A), size: 20),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 48),
                // Water amount
                RichText(
                  text: TextSpan(children: [
                    TextSpan(
                      text: '$_waterMl',
                      style: const TextStyle(
                        fontSize: 68, fontWeight: FontWeight.w900,
                        color: Color(0xFF1A1A1A), letterSpacing: -2,
                      ),
                    ),
                    const TextSpan(
                      text: ' ml',
                      style: TextStyle(
                          fontSize: 28, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
                    ),
                  ]),
                ),
                const SizedBox(height: 6),
                Text(
                  'Goal ${_settings.waterGoalMl}ml',
                  style: const TextStyle(
                      fontSize: 14, color: Colors.grey, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 64),
                // Action row: Remove | Cup | Custom
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _actionBtn(Icons.remove, _showRemoveSheet,
                        const Color(0xFFFFEBEE), const Color(0xFFE53935)),
                    const SizedBox(width: 24),
                    GestureDetector(
                      onTap: _addCup,
                      child: Transform.translate(
                        offset: const Offset(0, -10),
                        child: Image.asset(
                          'assets/images/water.png',
                          width: 88, height: 106,
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    _actionBtn(Icons.add, _showAddCustomSheet, _lightBlue, _blue),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '1 cup = ${_settings.cupSizeMl}ml',
                  style: const TextStyle(
                      fontSize: 14, color: Colors.grey, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(IconData icon, VoidCallback onTap, Color bg, Color iconColor) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 50, height: 50,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Icon(icon, color: iconColor, size: 24),
      ),
    );
  }
}

class _WaveProgressPainter extends CustomPainter {
  final double progress;
  final double phase;

  const _WaveProgressPainter({required this.progress, required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final waterTop = size.height * (1.0 - progress);
    const amp = 8.0;

    void drawLayer(Color color, double phaseOffset) {
      final paint = Paint()..color = color..style = PaintingStyle.fill;
      final path = Path();
      path.moveTo(0, waterTop);
      for (double x = 0; x <= size.width; x += 2) {
        final y = waterTop +
            amp * math.sin((x / size.width + phase + phaseOffset) * 2 * math.pi);
        path.lineTo(x, y);
      }
      path.lineTo(size.width, size.height);
      path.lineTo(0, size.height);
      path.close();
      canvas.drawPath(path, paint);
    }

    drawLayer(const Color(0xFFBBDEFB).withValues(alpha: 0.60), 0.0);
    drawLayer(const Color(0xFF90CAF9).withValues(alpha: 0.45), 0.5);
  }

  @override
  bool shouldRepaint(_WaveProgressPainter old) =>
      old.progress != progress || old.phase != phase;
}
