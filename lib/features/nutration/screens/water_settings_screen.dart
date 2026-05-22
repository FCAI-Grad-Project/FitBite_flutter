import 'package:flutter/material.dart';
import '../services/user_settings_service.dart';

class WaterSettingsScreen extends StatefulWidget {
  final UserSettings initial;
  final void Function(UserSettings) onSaved;

  const WaterSettingsScreen({
    super.key,
    required this.initial,
    required this.onSaved,
  });

  @override
  State<WaterSettingsScreen> createState() => _WaterSettingsScreenState();
}

class _WaterSettingsScreenState extends State<WaterSettingsScreen> {
  late int _goalMl;
  late int _cupSizeMl;
  late bool _notifEnabled;
  late List<bool> _notifDays;
  late TimeOfDay _notifTime;
  bool _saving = false;

  static const _blue = Color(0xFF1A7AC4);
  static const _dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  final _service = UserSettingsService();

  @override
  void initState() {
    super.initState();
    _goalMl = widget.initial.waterGoalMl;
    _cupSizeMl = widget.initial.cupSizeMl;
    _notifEnabled = widget.initial.notifEnabled;
    _notifDays = List.from(widget.initial.notifDays);
    final parts = widget.initial.notifTime.split(':');
    _notifTime = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 10,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 30,
    );
  }

  String get _daysLabel {
    final count = _notifDays.where((d) => d).length;
    if (count == 7) return 'Everyday';
    if (count == 0) return 'No days';
    return '$count days per week';
  }

  String get _timeLabel {
    final h = _notifTime.hour.toString().padLeft(2, '0');
    final m = _notifTime.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _editGoal() async {
    final ctrl = TextEditingController(text: _goalMl.toString());
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Daily Goal',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Goal',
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
            child: const Text('Save',
                style: TextStyle(fontWeight: FontWeight.w700, color: _blue)),
          ),
        ],
      ),
    );
    if (result != null) setState(() => _goalMl = result);
  }

  void _editVolume() async {
    final ctrl = TextEditingController(text: _cupSizeMl.toString());
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Cup Size',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Cup size',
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
            child: const Text('Save',
                style: TextStyle(fontWeight: FontWeight.w700, color: _blue)),
          ),
        ],
      ),
    );
    if (result != null) setState(() => _cupSizeMl = result);
  }

  void _pickDays() {
    final tempDays = List<bool>.from(_notifDays);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final count = tempDays.where((d) => d).length;
          final label = count == 7
              ? 'Everyday'
              : count == 0
                  ? 'None'
                  : '$count days per week';
          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Select days',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                    Text(label,
                        style: const TextStyle(
                            color: _blue,
                            fontWeight: FontWeight.w600,
                            fontSize: 14)),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(7, (i) {
                    return GestureDetector(
                      onTap: () =>
                          setModal(() => tempDays[i] = !tempDays[i]),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: tempDays[i]
                              ? _blue
                              : const Color(0xFFF0F0F0),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            _dayLabels[i],
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: tempDays[i]
                                  ? Colors.white
                                  : const Color(0xFF888888),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _blue,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                    ),
                    onPressed: () {
                      setState(() => _notifDays = List.from(tempDays));
                      Navigator.pop(ctx);
                    },
                    child: const Text('Done',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _notifTime,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
            colorScheme: const ColorScheme.light(primary: _blue)),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _notifTime = picked);
  }

  Future<void> _save() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Apply Changes',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content:
            const Text('Are you sure you want to save these settings?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child:
                const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm',
                style:
                    TextStyle(fontWeight: FontWeight.w700, color: _blue)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    final newSettings = UserSettings(
      cupSizeMl: _cupSizeMl,
      waterGoalMl: _goalMl,
      notifEnabled: _notifEnabled,
      notifDays: _notifDays,
      notifTime:
          '${_notifTime.hour.toString().padLeft(2, '0')}:${_notifTime.minute.toString().padLeft(2, '0')}',
    );

    final saved = await _service.saveSettings(newSettings);
    if (!mounted) return;
    setState(() => _saving = false);

    if (saved != null) {
      widget.onSaved(saved);
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Failed to save settings. Please try again.'),
        backgroundColor: Colors.red,
      ));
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
        title: const Text('Water Settings',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A1A))),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _sectionLabel('Customize'),
          const SizedBox(height: 8),
          _card([
            _tappableRow(
              label: 'Goal',
              value: '$_goalMl ml',
              onTap: _editGoal,
            ),
            const Divider(height: 1, indent: 16),
            _tappableRow(
              label: 'Volume',
              value: '1 cup = $_cupSizeMl ml',
              onTap: _editVolume,
            ),
          ]),
          const SizedBox(height: 24),
          _sectionLabel('Water notifications'),
          const SizedBox(height: 8),
          _card([
            _notifFreqRow(),
            const Divider(height: 1, indent: 16),
            _notifTimeRow(),
          ]),
          const SizedBox(height: 32),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _blue,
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

  Widget _tappableRow({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) =>
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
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

  Widget _notifFreqRow() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: _notifEnabled ? _pickDays : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _daysLabel,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: _notifEnabled
                                ? const Color(0xFF1A1A1A)
                                : Colors.grey,
                          ),
                        ),
                        if (_notifEnabled)
                          const Icon(Icons.chevron_right,
                              size: 16, color: Colors.grey),
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text('Frequency',
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
            ),
            Switch(
              value: _notifEnabled,
              activeThumbColor: Colors.white,
              activeTrackColor: _blue,
              onChanged: (v) => setState(() => _notifEnabled = v),
            ),
          ],
        ),
      );

  Widget _notifTimeRow() => InkWell(
        onTap: _notifEnabled ? _pickTime : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _timeLabel,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: _notifEnabled
                            ? const Color(0xFF1A1A1A)
                            : Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text('Time',
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right,
                  size: 16,
                  color: _notifEnabled ? Colors.grey : Colors.grey[400]),
            ],
          ),
        ),
      );
}
