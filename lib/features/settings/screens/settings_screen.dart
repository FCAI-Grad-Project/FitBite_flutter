import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/notification_service.dart';
import '../models/app_settings.dart';
import '../services/settings_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _service = SettingsService();
  AppSettings _settings = AppSettings.defaults;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await _service.getSettings();
    if (mounted) setState(() { _settings = s; _loading = false; });
  }

  Future<void> _update(AppSettings updated) async {
    setState(() { _saving = true; _settings = updated; });
    await _service.updateSettings(updated);
    await NotificationService.applySettings(updated);
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Notification Settings'),
        backgroundColor: AppTheme.surface,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryTeal))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _SectionCard(
                  title: 'Notifications',
                  children: [
                    _ToggleTile(
                      label: 'Enable notifications',
                      value: _settings.notificationsEnabled,
                      onChanged: (v) => _update(_settings.copyWith(notificationsEnabled: v)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  title: 'Meal Reminders',
                  children: [
                    _ToggleTile(
                      label: 'Meal reminders',
                      value: _settings.mealRemindersEnabled,
                      enabled: _settings.notificationsEnabled,
                      onChanged: (v) => _update(_settings.copyWith(mealRemindersEnabled: v)),
                    ),
                    const Divider(height: 1),
                    _TimeTile(
                      label: 'Breakfast',
                      time: _settings.breakfastTime,
                      enabled: _settings.notificationsEnabled && _settings.mealRemindersEnabled,
                      onChanged: (t) => _update(_settings.copyWith(breakfastTime: t)),
                    ),
                    const Divider(height: 1),
                    _TimeTile(
                      label: 'Lunch',
                      time: _settings.lunchTime,
                      enabled: _settings.notificationsEnabled && _settings.mealRemindersEnabled,
                      onChanged: (t) => _update(_settings.copyWith(lunchTime: t)),
                    ),
                    const Divider(height: 1),
                    _TimeTile(
                      label: 'Dinner',
                      time: _settings.dinnerTime,
                      enabled: _settings.notificationsEnabled && _settings.mealRemindersEnabled,
                      onChanged: (t) => _update(_settings.copyWith(dinnerTime: t)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  title: 'Water Reminder',
                  children: [
                    _ToggleTile(
                      label: 'Water reminder',
                      value: _settings.waterReminderEnabled,
                      enabled: _settings.notificationsEnabled,
                      onChanged: (v) => _update(_settings.copyWith(waterReminderEnabled: v)),
                    ),
                  ],
                ),
                if (_saving)
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.primaryTeal,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.grey,
              letterSpacing: 0.5,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _ToggleTile extends StatelessWidget {
  final String label;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const _ToggleTile({
    required this.label,
    required this.value,
    this.enabled = true,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      title: Text(
        label,
        style: TextStyle(
          fontSize: 15,
          color: enabled ? Colors.black87 : Colors.grey,
        ),
      ),
      value: value,
      onChanged: enabled ? onChanged : null,
      activeTrackColor: AppTheme.primaryTeal,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    );
  }
}

class _TimeTile extends StatelessWidget {
  final String label;
  final String time;
  final bool enabled;
  final ValueChanged<String> onChanged;

  const _TimeTile({
    required this.label,
    required this.time,
    this.enabled = true,
    required this.onChanged,
  });

  Future<void> _pick(BuildContext context) async {
    final parts = time.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 8,
      minute: int.tryParse(parts[1]) ?? 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      final h = picked.hour.toString().padLeft(2, '0');
      final m = picked.minute.toString().padLeft(2, '0');
      onChanged('$h:$m');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(
        label,
        style: TextStyle(
          fontSize: 15,
          color: enabled ? Colors.black87 : Colors.grey,
        ),
      ),
      trailing: Text(
        time,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: enabled ? AppTheme.primaryTeal : Colors.grey,
        ),
      ),
      onTap: enabled ? () => _pick(context) : null,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    );
  }
}
