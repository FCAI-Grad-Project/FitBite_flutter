import 'package:flutter/material.dart';
import '../../../core/services/notification_service.dart';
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
  bool _saving = false;

  static const _green = Color(0xFF8BC53F);

  final _service = UserSettingsService();

  @override
  void initState() {
    super.initState();
    _goalMl = widget.initial.waterGoalMl;
    _cupSizeMl = widget.initial.cupSizeMl;
    _notifEnabled = widget.initial.notifEnabled;
  }

  void _editGoal() {
    final ctrl = TextEditingController(text: _goalMl.toString());
    _showInputSheet(
      title: 'Daily Water Goal',
      controller: ctrl,
      suffix: 'ml',
      icon: Icons.water_drop_outlined,
      onSave: () {
        final v = int.tryParse(ctrl.text);
        if (v != null && v > 0) {
          setState(() => _goalMl = v);
          _saveImmediate();
        }
      },
    );
  }

  void _editCupSize() {
    final ctrl = TextEditingController(text: _cupSizeMl.toString());
    _showInputSheet(
      title: 'Cup Size',
      controller: ctrl,
      suffix: 'ml',
      icon: Icons.local_cafe_outlined,
      onSave: () {
        final v = int.tryParse(ctrl.text);
        if (v != null && v > 0) {
          setState(() => _cupSizeMl = v);
          _saveImmediate();
        }
      },
    );
  }

  Future<void> _saveImmediate() async {
    final settings = UserSettings(
      cupSizeMl: _cupSizeMl,
      waterGoalMl: _goalMl,
      notifEnabled: _notifEnabled,
      notifDays: widget.initial.notifDays,
      notifTime: widget.initial.notifTime,
    );
    final saved = await _service.saveSettings(settings);
    if (saved != null && mounted) widget.onSaved(saved);
  }

  void _showInputSheet({
    required String title,
    required TextEditingController controller,
    required String suffix,
    required IconData icon,
    required VoidCallback onSave,
  }) {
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
                    color: const Color(0xFFF3FFE4),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: _green, size: 24),
                ),
                const SizedBox(width: 12),
                Text(title,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
              ]),
              const SizedBox(height: 20),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: InputDecoration(
                  suffixText: suffix,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _green, width: 2),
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
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF888888))),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      onSave();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _green,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Save',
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

  Future<void> _save() async {
    setState(() => _saving = true);
    final newSettings = UserSettings(
      cupSizeMl: _cupSizeMl,
      waterGoalMl: _goalMl,
      notifEnabled: _notifEnabled,
      notifDays: widget.initial.notifDays,
      notifTime: widget.initial.notifTime,
    );
    final saved = await _service.saveSettings(newSettings);
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved != null) {
      widget.onSaved(saved);
      NotificationService.applyFromServer();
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
      backgroundColor: const Color(0xFFF4F6F4),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F6F4),
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1A1A1A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Water Settings',
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _sectionLabel('Hydration'),
          const SizedBox(height: 8),
          _card([
            _settingRow(
              icon: Icons.water_drop_outlined,
              iconBg: const Color(0xFFE3F2FD),
              iconColor: const Color(0xFF1A7AC4),
              label: 'Daily Goal',
              value: '$_goalMl ml',
              onTap: _editGoal,
            ),
            const Divider(height: 1, indent: 68, endIndent: 16),
            _settingRow(
              icon: Icons.local_cafe_outlined,
              iconBg: const Color(0xFFF3FFE4),
              iconColor: _green,
              label: 'Cup Size',
              value: '$_cupSizeMl ml',
              onTap: _editCupSize,
            ),
          ]),
          const SizedBox(height: 24),
          _sectionLabel('Notifications'),
          const SizedBox(height: 8),
          _card([
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: _notifEnabled
                        ? const Color(0xFFF3FFE4)
                        : const Color(0xFFF5F5F5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.notifications_outlined,
                    color: _notifEnabled ? _green : const Color(0xFFBBBBBB),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Water Reminders',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1A1A1A))),
                      const SizedBox(height: 2),
                      Text(
                        _notifEnabled ? 'Enabled' : 'Disabled',
                        style: TextStyle(
                            fontSize: 12,
                            color: _notifEnabled ? _green : const Color(0xFF888888)),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _notifEnabled,
                  activeThumbColor: Colors.white,
                  activeTrackColor: _green,
                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: const Color(0xFFDDDDDD),
                  onChanged: (v) => setState(() => _notifEnabled = v),
                ),
              ]),
            ),
          ]),
          const SizedBox(height: 32),
          Container(
            height: 54,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF5E9E1A), Color(0xFF8BC53F)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _saving ? null : _save,
                borderRadius: BorderRadius.circular(16),
                child: Center(
                  child: _saving
                      ? const SizedBox(
                          height: 20, width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Save Changes',
                          style: TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 2),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF888888))),
      );

  Widget _card(List<Widget> children) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(children: children),
      );

  Widget _settingRow({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
            ),
            Text(value,
                style: const TextStyle(fontSize: 14, color: Color(0xFF888888))),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, size: 18, color: Color(0xFFCCCCCC)),
          ]),
        ),
      );
}
