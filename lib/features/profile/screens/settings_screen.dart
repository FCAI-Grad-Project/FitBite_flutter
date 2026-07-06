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
    try {
      final s = await _service.getSettings();
      if (mounted) {
        setState(() {
          _settings = s;
          _loading = false;
        });
      }
    } catch (_) {
      // Keep showing AppSettings.defaults rather than an infinite spinner;
      // the user's real settings (and any already-scheduled reminders) are
      // untouched — this only affects what this screen displays.
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _update(AppSettings updated) async {
    final previous = _settings;
    setState(() {
      _saving = true;
      _settings = updated;
    });
    final saved = await _service.updateSettings(updated);
    if (saved != null) {
      await NotificationService.applySettings(saved);
    } else if (mounted) {
      // Backend PATCH failed — revert the optimistic toggle instead of
      // leaving the UI showing a state that was never actually persisted
      // (it would otherwise get silently reverted on the next app open).
      setState(() => _settings = previous);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Failed to save settings. Please try again.'),
        backgroundColor: Colors.red,
      ));
    }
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
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.brandGreen),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _SectionCard(
                  title: 'Notifications',
                  children: [
                    _ToggleTile(
                      label: 'Enable notifications',
                      value: _settings.notificationsEnabled,
                      onChanged: (v) =>
                          _update(_settings.copyWith(notificationsEnabled: v)),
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
                      onChanged: (v) =>
                          _update(_settings.copyWith(mealRemindersEnabled: v)),
                    ),
                    const Divider(height: 1),
                    _TimeTile(
                      label: 'Breakfast',
                      time: _settings.breakfastTime,
                      enabled:
                          _settings.notificationsEnabled &&
                          _settings.mealRemindersEnabled,
                      onChanged: (t) =>
                          _update(_settings.copyWith(breakfastTime: t)),
                    ),
                    const Divider(height: 1),
                    _TimeTile(
                      label: 'Lunch',
                      time: _settings.lunchTime,
                      enabled:
                          _settings.notificationsEnabled &&
                          _settings.mealRemindersEnabled,
                      onChanged: (t) =>
                          _update(_settings.copyWith(lunchTime: t)),
                    ),
                    const Divider(height: 1),
                    _TimeTile(
                      label: 'Dinner',
                      time: _settings.dinnerTime,
                      enabled:
                          _settings.notificationsEnabled &&
                          _settings.mealRemindersEnabled,
                      onChanged: (t) =>
                          _update(_settings.copyWith(dinnerTime: t)),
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
                      onChanged: (v) =>
                          _update(_settings.copyWith(waterReminderEnabled: v)),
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
                          color: AppTheme.brandGreen,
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
      activeTrackColor: AppTheme.brandGreen,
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
    final h24 = int.tryParse(parts[0]) ?? 8;
    final initMin = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    final initIsAm = h24 < 12;
    final initH12 = h24 % 12 == 0 ? 12 : h24 % 12;

    // Infinite circular scroll: use large total counts divisible by real counts
    const int hourTotal = 12000; // 12000 / 12 = 1000 full loops
    const int minTotal = 60000;  // 60000 / 60 = 1000 full loops
    final hourCtrl = FixedExtentScrollController(
      initialItem: hourTotal ~/ 2 + (initH12 - 1),
    );
    final minCtrl = FixedExtentScrollController(
      initialItem: minTotal ~/ 2 + initMin,
    );

    // Meal-aware header
    final IconData mealIcon;
    final Color mealColor;
    final String mealSubtitle;
    final l = label.toLowerCase();
    if (l.contains('break')) {
      mealIcon = Icons.wb_twilight;
      mealColor = const Color(0xFFFF8F00);
      mealSubtitle = 'Start your day right';
    } else if (l.contains('lunch')) {
      mealIcon = Icons.wb_sunny;
      mealColor = const Color(0xFF43A047);
      mealSubtitle = 'Midday energy boost';
    } else if (l.contains('dinner')) {
      mealIcon = Icons.nights_stay;
      mealColor = const Color(0xFF5C6BC0);
      mealSubtitle = 'Evening wind-down';
    } else {
      mealIcon = Icons.alarm;
      mealColor = AppTheme.brandGreen;
      mealSubtitle = 'Set your reminder time';
    }

    const itemExtent = 60.0;
    const pickerH = 180.0;
    const highlightTop = (pickerH - itemExtent) / 2;

    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        int selHour = initH12;
        int selMin = initMin;
        bool isAm = initIsAm;

        return StatefulBuilder(
          builder: (ctx, setSt) {
            void confirm() {
              final h = isAm
                  ? (selHour == 12 ? 0 : selHour)
                  : (selHour == 12 ? 12 : selHour + 12);
              Navigator.pop(
                ctx,
                '${h.toString().padLeft(2, '0')}:${selMin.toString().padLeft(2, '0')}',
              );
            }

            Widget wheel({
              required FixedExtentScrollController controller,
              required int totalCount,
              required ValueChanged<int> onRawChanged,
              required String Function(int) labelOf,
              required bool Function(int) isSelected,
            }) {
              return SizedBox(
                height: pickerH,
                child: ListWheelScrollView.useDelegate(
                  controller: controller,
                  itemExtent: itemExtent,
                  perspective: 0.004,
                  diameterRatio: 1.6,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: onRawChanged,
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: totalCount,
                    builder: (_, i) {
                      final isSel = isSelected(i);
                      return Center(
                        child: Text(
                          labelOf(i),
                          style: TextStyle(
                            color: isSel
                                ? AppTheme.brandGreen
                                : const Color(0xFFCCCCCC),
                            fontSize: isSel ? 42 : 28,
                            fontWeight: isSel
                                ? FontWeight.w800
                                : FontWeight.w400,
                            letterSpacing: -1,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              );
            }

            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // drag handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0E0E0),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // meal-aware header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: mealColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(mealIcon, color: mealColor, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$label Reminder',
                            style: const TextStyle(
                              color: Color(0xFF1A1A1A),
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            mealSubtitle,
                            style: const TextStyle(
                              color: Color(0xFF888888),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // wheels + highlight band
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        top: highlightTop,
                        left: 0,
                        right: 0,
                        child: Container(
                          height: itemExtent,
                          decoration: BoxDecoration(
                            color: AppTheme.brandGreen.withValues(alpha: 0.07),
                            borderRadius: BorderRadius.circular(12),
                            border: Border(
                              top: BorderSide(
                                color: AppTheme.brandGreen.withValues(alpha: 0.4),
                                width: 1.5,
                              ),
                              bottom: BorderSide(
                                color: AppTheme.brandGreen.withValues(alpha: 0.4),
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          // hour — infinite circular
                          Expanded(
                            child: wheel(
                              controller: hourCtrl,
                              totalCount: hourTotal,
                              onRawChanged: (i) =>
                                  setSt(() => selHour = (i % 12) + 1),
                              labelOf: (i) =>
                                  ((i % 12) + 1).toString().padLeft(2, '0'),
                              isSelected: (i) =>
                                  (i % 12) == (selHour - 1),
                            ),
                          ),
                          // colon separator
                          const Padding(
                            padding: EdgeInsets.only(bottom: 4),
                            child: Text(
                              ':',
                              style: TextStyle(
                                color: Color(0xFF333333),
                                fontSize: 44,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          // minute — infinite circular
                          Expanded(
                            child: wheel(
                              controller: minCtrl,
                              totalCount: minTotal,
                              onRawChanged: (i) =>
                                  setSt(() => selMin = i % 60),
                              labelOf: (i) =>
                                  (i % 60).toString().padLeft(2, '0'),
                              isSelected: (i) => (i % 60) == selMin,
                            ),
                          ),
                          const SizedBox(width: 16),
                          // AM / PM toggle
                          Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F5F5),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: ['AM', 'PM'].map((seg) {
                                final sel = seg == 'AM' ? isAm : !isAm;
                                return GestureDetector(
                                  onTap: () =>
                                      setSt(() => isAm = seg == 'AM'),
                                  child: AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 200),
                                    margin: const EdgeInsets.all(4),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: sel
                                          ? AppTheme.brandGreen
                                          : Colors.transparent,
                                      borderRadius:
                                          BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      seg,
                                      style: TextStyle(
                                        color: sel
                                            ? Colors.white
                                            : const Color(0xFF888888),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // confirm button
                  Container(
                    height: 52,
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
                        onTap: confirm,
                        borderRadius: BorderRadius.circular(16),
                        child: Center(
                          child: Text(
                            'Set $label Time',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            );
          },
        );
      },
    );

    hourCtrl.dispose();
    minCtrl.dispose();

    if (result != null) onChanged(result);
  }

  String _formatTime(String t) {
    final parts = t.split(':');
    final h24 = int.tryParse(parts[0]) ?? 0;
    final min = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    final amPm = h24 < 12 ? 'AM' : 'PM';
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    return '${h12.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')} $amPm';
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
        _formatTime(time),
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: enabled ? AppTheme.brandGreen : Colors.grey,
        ),
      ),
      onTap: enabled ? () => _pick(context) : null,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    );
  }
}
