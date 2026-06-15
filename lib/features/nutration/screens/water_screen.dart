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
              child:
                  const Text('Cancel', style: TextStyle(color: Colors.grey))),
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
      final before = _waterMl;
      setState(() => _waterMl += amount);
      final newTotal = await widget.onAddToBackend?.call(amount);
      if (mounted) {
        setState(() => _waterMl = newTotal ?? before);
        widget.onChanged(_waterMl, _settings);
      }
    }
  }

  void _showRemoveDialog() async {
    final ctrl =
        TextEditingController(text: _settings.cupSizeMl.toString());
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
              child:
                  const Text('Cancel', style: TextStyle(color: Colors.grey))),
          TextButton(
            onPressed: () {
              final v = int.tryParse(ctrl.text);
              if (v != null && v > 0) Navigator.pop(ctx, v);
            },
            child: const Text('Remove',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: Colors.red)),
          ),
        ],
      ),
    );
    if (amount != null && mounted) {
      final before = _waterMl;
      setState(() => _waterMl = (_waterMl - amount).clamp(0, 999999));
      final newTotal = await widget.onRemoveFromBackend?.call(amount);
      if (mounted) {
        setState(() => _waterMl = newTotal ?? before);
        widget.onChanged(_waterMl, _settings);
      }
    }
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
                  'Goal ${_settings.waterGoalMl}ml',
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
                      child: Transform.translate(
                        offset: const Offset(0, -10),
                        child: Image.asset(
                          'assets/images/water.png',
                          width: 88,
                          height: 106,
                        ),
                      ),
                    ),
                    const SizedBox(width: 36),
                    _actionBtn(Icons.edit_outlined, _showAddCustomDialog),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '${_settings.cupSizeMl}ml',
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
