import 'package:flutter/material.dart';
import '../services/body_service.dart';
import '../../setup/service/profile_service.dart';
import '../../setup/models/profile_models.dart';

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
  BodyLogEntry? _entry;

  static const _green = Color(0xFF8BC53F);
  static const _lightGreen = Color(0xFFF3FFE4);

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

  Future<void> _editField(String label, String unit, double current, void Function(double) onSet) async {
    final ctrl = TextEditingController(text: current > 0 ? current.toStringAsFixed(1) : '');
    final result = await showModalBottomSheet<double>(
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
                  decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 20),
              Text(label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Enter $label',
                  suffixText: unit,
                  filled: true,
                  fillColor: _lightGreen,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _green, width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    final v = double.tryParse(ctrl.text);
                    if (v != null && v > 0) Navigator.pop(ctx, v);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _green,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Save', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (result != null) setState(() => onSet(result));
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final entry = await _bodyService.saveBodyLog(
        widget.date, _weightKg, _heightCm, _waistCm, existingId: _entryId,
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
            backgroundColor: _green,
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
          content: Text('Save failed: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (_entryId == null) return;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 36),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 20),
              Container(
                width: 60, height: 60,
                decoration: const BoxDecoration(color: Color(0xFFFFEBEE), shape: BoxShape.circle),
                child: const Icon(Icons.delete_outline_rounded, color: Color(0xFFE53935), size: 30),
              ),
              const SizedBox(height: 16),
              const Text('Delete Entry',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
              const SizedBox(height: 8),
              const Text('Delete body measurements for this date?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Color(0xFF888888))),
              const SizedBox(height: 24),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.grey.shade300),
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
                    onPressed: () => Navigator.pop(ctx, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE53935),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Delete', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    final ok = await _bodyService.deleteBodyLog(widget.date, _entryId!);
    if (ok && mounted) {
      setState(() { _entry = null; _entryId = null; _weightKg = 0; _heightCm = 0; _waistCm = 0; });
      widget.onSaved(0, 0, 0);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Entry deleted'),
        backgroundColor: _green,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F4),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1A1A1A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Body Measurements',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
        centerTitle: true,
        actions: [
          if (_entryId != null)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFE53935)),
              onPressed: _delete,
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: const Color(0xFFEEEEEE)),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _green))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── BMI banner ──────────────────────────────────────
                  if (_entry != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            _entry!.bmi.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 72, fontWeight: FontWeight.w900,
                              color: Color(0xFF1A1A1A), height: 1.0,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text('BMI',
                              style: TextStyle(fontSize: 14, color: Color(0xFF888888), fontWeight: FontWeight.w600)),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            decoration: BoxDecoration(
                              color: _bmiColor(_entry!.bmi).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _bmiLabel(_entry!.bmi),
                              style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700,
                                color: _bmiColor(_entry!.bmi),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // ── Measurements ────────────────────────────────────
                  _sectionLabel('MEASUREMENTS'),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
                      ],
                    ),
                    child: Column(
                      children: [
                        _metricRow(
                          icon: Icons.monitor_weight_outlined,
                          label: 'Weight',
                          value: _weightKg > 0 ? '${_weightKg.toStringAsFixed(1)} kg' : '—',
                          onTap: () => _editField('Weight', 'kg', _weightKg, (v) => _weightKg = v),
                        ),
                        const Divider(height: 1, color: Color(0xFFF0F0F0), indent: 16, endIndent: 16),
                        _metricRow(
                          icon: Icons.height,
                          label: 'Height',
                          value: _heightCm > 0 ? '${_heightCm.toStringAsFixed(1)} cm' : '—',
                          onTap: () => _editField('Height', 'cm', _heightCm, (v) => _heightCm = v),
                        ),
                        const Divider(height: 1, color: Color(0xFFF0F0F0), indent: 16, endIndent: 16),
                        _metricRow(
                          icon: Icons.straighten,
                          label: 'Waist',
                          value: _waistCm > 0 ? '${_waistCm.toStringAsFixed(1)} cm' : '—',
                          onTap: () => _editField('Waist', 'cm', _waistCm, (v) => _waistCm = v),
                        ),
                      ],
                    ),
                  ),

                  // ── Calculated stats ────────────────────────────────
                  if (_entry != null) ...[
                    const SizedBox(height: 20),
                    _sectionLabel('CALCULATED'),
                    const SizedBox(height: 8),
                    _statsGrid(),
                  ],

                  const SizedBox(height: 24),

                  // ── Save button ─────────────────────────────────────
                  SizedBox(
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _green,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: _saving
                          ? const SizedBox(
                              height: 22, width: 22,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Text('Save Measurements',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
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
    if (bmi < 25) return _green;
    if (bmi < 30) return Colors.orange;
    return Colors.red;
  }

  Widget _statsGrid() {
    final e = _entry!;
    final stats = [
      (Icons.local_fire_department_outlined, 'BMR', '${e.bmr.toStringAsFixed(0)} kcal'),
      (Icons.bolt_outlined, 'TDEE', '${e.tdee.toStringAsFixed(0)} kcal'),
      (Icons.fitness_center_outlined, 'LBM', '${e.lbmKg.toStringAsFixed(1)} kg'),
      (Icons.monitor_weight_outlined, 'IBW', '${e.ibwKg.toStringAsFixed(1)} kg'),
    ];
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 2.2,
      children: stats.map((s) => _statCard(s.$1, s.$2, s.$3)).toList(),
    );
  }

  Widget _statCard(IconData icon, String label, String value) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6, offset: const Offset(0, 2)),
          ],
        ),
        child: Row(
          children: [
            const SizedBox(width: 14),
            Container(
              width: 36, height: 36,
              decoration: const BoxDecoration(color: _lightGreen, shape: BoxShape.circle),
              child: Icon(icon, size: 18, color: _green),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF888888))),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
              ],
            ),
          ],
        ),
      );

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 0),
        child: Text(text,
            style: const TextStyle(
              fontSize: 11, fontWeight: FontWeight.w700,
              color: Color(0xFF888888), letterSpacing: 0.8,
            )),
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 40, height: 40,
                decoration: const BoxDecoration(color: _lightGreen, shape: BoxShape.circle),
                child: Icon(icon, size: 20, color: _green),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(label,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
              ),
              Text(value,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF8BC53F))),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, size: 18, color: Color(0xFFCCCCCC)),
            ],
          ),
        ),
      );
}
