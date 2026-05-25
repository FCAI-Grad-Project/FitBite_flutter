import 'package:flutter/material.dart';
import '../services/body_service.dart';
import '../../profile/services/profile_service.dart';
import '../../profile/models/profile_model.dart';

class BodyMeasurementsScreen extends StatefulWidget {
  final DateTime date;
  final double initialWeight;
  final double initialHeight;
  final double initialWaist;
  final void Function(double weight, double height, double waist) onSaved;

  const BodyMeasurementsScreen({
    super.key,
    required this.date,
    required this.initialWeight,
    required this.initialHeight,
    required this.initialWaist,
    required this.onSaved,
  });

  @override
  State<BodyMeasurementsScreen> createState() => _BodyMeasurementsScreenState();
}

class _BodyMeasurementsScreenState extends State<BodyMeasurementsScreen> {
  late double _weightKg;
  late double _heightCm;
  late double _waistCm;
  bool _loading = true;
  bool _saving = false;
  String? _entryId;

  // last server-calculated entry; shown once data is saved/loaded
  BodyLogEntry? _entry;

  static const _blue = Color(0xFF1A7AC4);
  static const _lightBlue = Color(0xFFE3F2FD);

  final _bodyService = BodyService();

  @override
  void initState() {
    super.initState();
    _weightKg = widget.initialWeight;
    _heightCm = widget.initialHeight;
    _waistCm = widget.initialWaist;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _bodyService.getBodyForDate(widget.date),
        ProfileService().getMe(),
      ]);

      final entry = results[0] as BodyLogEntry?;
      final profile = results[1] as UserProfileData;

      if (!mounted) return;
      setState(() {
        if (entry != null) {
          _entry = entry;
          _entryId = entry.id.isNotEmpty ? entry.id : null;
          _weightKg = entry.weightKg;
          _heightCm = entry.heightCm;
          _waistCm = entry.waistCm;
        } else if (profile.weight > 0) {
          _weightKg = profile.weight;
          _heightCm = profile.height;
          _waistCm = profile.waistCm;
        }
      });
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }


  // ── actions ───────────────────────────────────────────────────

  Future<void> _edit(
    String label,
    String unit,
    double current,
    void Function(double) onSet,
  ) async {
    final ctrl = TextEditingController(
      text: current > 0 ? current.toStringAsFixed(1) : '',
    );
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(label,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
            suffixText: unit,
            focusedBorder: const OutlineInputBorder(
              borderSide: BorderSide(color: _blue, width: 2),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text);
              if (v != null && v > 0) Navigator.pop(ctx, v);
            },
            child: const Text('Save',
                style: TextStyle(fontWeight: FontWeight.w700, color: _blue)),
          ),
        ],
      ),
    );
    if (result != null) setState(() => onSet(result));
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final entry = await _bodyService.saveBodyLog(
        widget.date,
        _weightKg,
        _heightCm,
        _waistCm,
        existingId: _entryId,
      );
      if (mounted) {
        if (entry != null) {
          setState(() {
            _entry = entry;
            _entryId = entry.id.isNotEmpty ? entry.id : _entryId;
          });
          widget.onSaved(_weightKg, _heightCm, _waistCm);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Saved successfully'),
            backgroundColor: _blue,
            duration: Duration(seconds: 2),
          ));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Save failed. Please try again.'),
            backgroundColor: Colors.red,
          ));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              'Save failed: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (_entryId == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Entry',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content: const Text('Delete body measurements for this date?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete',
                style: TextStyle(fontWeight: FontWeight.w700, color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    final ok = await _bodyService.deleteBodyLog(widget.date, _entryId!);
    if (ok && mounted) {
      setState(() {
        _entry = null;
        _entryId = null;
        _weightKg = 0;
        _heightCm = 0;
        _waistCm = 0;
      });
      widget.onSaved(0, 0, 0);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Entry deleted'),
        backgroundColor: _blue,
      ));
    }
  }

  // ── UI ────────────────────────────────────────────────────────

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
              child: CustomPaint(painter: _BodyWavePainter()),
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
                      const Text('Body',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A1A1A))),
                      if (_entryId != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: GestureDetector(
                            onTap: _delete,
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                  color: Color(0xFFFFF0F0),
                                  shape: BoxShape.circle),
                              child: const Icon(Icons.delete_outline,
                                  color: Colors.redAccent, size: 20),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(color: _blue))
                      : SingleChildScrollView(
                          padding:
                              const EdgeInsets.fromLTRB(16, 8, 16, 240),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_entry != null) ...[
                                const SizedBox(height: 16),
                                Center(
                                  child: Column(
                                    children: [
                                      RichText(
                                        text: TextSpan(
                                          text: _entry!.bmi.toStringAsFixed(1),
                                          style: const TextStyle(
                                            fontSize: 68,
                                            fontWeight: FontWeight.w900,
                                            color: Color(0xFF1A1A1A),
                                            letterSpacing: -2,
                                          ),
                                        ),
                                      ),
                                      const Text('BMI',
                                          style: TextStyle(
                                              fontSize: 14,
                                              color: Colors.grey,
                                              fontWeight: FontWeight.w500)),
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: _bmiColor(_entry!.bmi)
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          _bmiLabel(_entry!.bmi),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: _bmiColor(_entry!.bmi),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 32),
                              ] else
                                const SizedBox(height: 24),
                              _sectionLabel('MEASUREMENTS'),
                              const SizedBox(height: 8),
                              _card([
                                _metricRow(
                                  icon: Icons.monitor_weight_outlined,
                                  label: 'Weight',
                                  value: _weightKg > 0
                                      ? '${_weightKg.toStringAsFixed(1)} kg'
                                      : '—',
                                  onTap: () => _edit('Weight', 'kg',
                                      _weightKg, (v) => _weightKg = v),
                                ),
                                const Divider(height: 1, indent: 16),
                                _metricRow(
                                  icon: Icons.height,
                                  label: 'Height',
                                  value: _heightCm > 0
                                      ? '${_heightCm.toStringAsFixed(1)} cm'
                                      : '—',
                                  onTap: () => _edit('Height', 'cm',
                                      _heightCm, (v) => _heightCm = v),
                                ),
                                const Divider(height: 1, indent: 16),
                                _metricRow(
                                  icon: Icons.straighten,
                                  label: 'Waist',
                                  value: _waistCm > 0
                                      ? '${_waistCm.toStringAsFixed(1)} cm'
                                      : '—',
                                  onTap: () => _edit('Waist', 'cm',
                                      _waistCm, (v) => _waistCm = v),
                                ),
                              ]),
                              if (_entry != null) ...[
                                const SizedBox(height: 24),
                                _sectionLabel('CALCULATED'),
                                const SizedBox(height: 8),
                                _statsGrid(),
                              ],
                              const SizedBox(height: 32),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _blue,
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(16)),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 16),
                                  elevation: 0,
                                ),
                                onPressed: _saving ? null : _save,
                                child: _saving
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2),
                                      )
                                    : const Text('Save Measurements',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 16)),
                              ),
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

  String _bmiLabel(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Overweight';
    return 'Obese';
  }

  Color _bmiColor(double bmi) {
    if (bmi < 18.5) return Colors.orange;
    if (bmi < 25) return _blue;
    if (bmi < 30) return Colors.orange;
    return Colors.red;
  }

  Widget _statsGrid() {
    final e = _entry!;
    final stats = [
      ('BMR', '${e.bmr.toStringAsFixed(0)} kcal'),
      ('TDEE', '${e.tdee.toStringAsFixed(0)} kcal'),
      ('LBM', '${e.lbmKg.toStringAsFixed(1)} kg'),
      ('IBW', '${e.ibwKg.toStringAsFixed(1)} kg'),
    ];
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 2.4,
      children: stats.map((s) => _statCard(s.$1, s.$2)).toList(),
    );
  }

  Widget _statCard(String label, String value) => Container(
        decoration: BoxDecoration(
          color: _lightBlue,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _blue)),
            const SizedBox(height: 2),
            Text(value,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A1A))),
          ],
        ),
      );

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(text,
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF888888),
                letterSpacing: 0.8)),
      );

  Widget _card(List<Widget> children) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFD6E8F5)),
          boxShadow: [
            BoxShadow(
              color: _blue.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(children: children),
      );

  Widget _metricRow({
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                    color: _lightBlue,
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 18, color: _blue),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A1A))),
              ),
              Text(value,
                  style: const TextStyle(fontSize: 14, color: Colors.grey)),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
            ],
          ),
        ),
      );
}

class _BodyWavePainter extends CustomPainter {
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
