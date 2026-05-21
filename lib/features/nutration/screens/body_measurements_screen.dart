import 'package:flutter/material.dart';
import '../../profile/models/profile_model.dart';
import '../../profile/services/profile_service.dart';

class BodyMeasurementsScreen extends StatefulWidget {
  final UserProfileData initial;
  final void Function(UserProfileData) onSaved;

  const BodyMeasurementsScreen({
    super.key,
    required this.initial,
    required this.onSaved,
  });

  @override
  State<BodyMeasurementsScreen> createState() => _BodyMeasurementsScreenState();
}

class _BodyMeasurementsScreenState extends State<BodyMeasurementsScreen> {
  late double _weightKg;
  late double _heightCm;
  late double _waistCm;
  bool _saving = false;

  static const _accent = Color(0xFF7E57C2);

  @override
  void initState() {
    super.initState();
    _weightKg = widget.initial.weight;
    _heightCm = widget.initial.height;
    _waistCm  = widget.initial.waistCm;
  }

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
          keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
            suffixText: unit,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text);
              if (v != null && v > 0) Navigator.pop(ctx, v);
            },
            child: const Text('Save',
                style:
                    TextStyle(fontWeight: FontWeight.w700, color: _accent)),
          ),
        ],
      ),
    );
    if (result != null) setState(() => onSet(result));
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final updated = widget.initial.copyWith(
        weight:  _weightKg,
        height:  _heightCm,
        waistCm: _waistCm,
      );
      final result = await ProfileService().updateMe(updated);
      widget.onSaved(result);
      if (mounted) Navigator.pop(context);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F7FA),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
                color: Color(0xFFF0F0F0), shape: BoxShape.circle),
            child: const Icon(Icons.chevron_left,
                color: Color(0xFF1A1A1A)),
          ),
        ),
        title: const Text('Body',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A1A))),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _sectionLabel('Measurements'),
          const SizedBox(height: 8),
          _card([
            _metricRow(
              icon: Icons.monitor_weight_outlined,
              label: 'Weight',
              value: _weightKg > 0
                  ? '${_weightKg.toStringAsFixed(1)} kg'
                  : '—',
              onTap: () =>
                  _edit('Weight', 'kg', _weightKg, (v) => _weightKg = v),
            ),
            const Divider(height: 1, indent: 16),
            _metricRow(
              icon: Icons.height,
              label: 'Height',
              value: _heightCm > 0
                  ? '${_heightCm.toStringAsFixed(1)} cm'
                  : '—',
              onTap: () =>
                  _edit('Height', 'cm', _heightCm, (v) => _heightCm = v),
            ),
            const Divider(height: 1, indent: 16),
            _metricRow(
              icon: Icons.straighten,
              label: 'Waist',
              value:
                  _waistCm > 0 ? '${_waistCm.toStringAsFixed(1)} cm' : '—',
              onTap: () =>
                  _edit('Waist', 'cm', _waistCm, (v) => _waistCm = v),
            ),
          ]),
          const SizedBox(height: 32),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _accent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              padding: const EdgeInsets.symmetric(vertical: 16),
              elevation: 0,
            ),
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : const Text('Save',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16)),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF888888))),
      );

  Widget _card(List<Widget> children) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE8EDE8)),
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
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 20, color: _accent),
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
              const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
            ],
          ),
        ),
      );
}
