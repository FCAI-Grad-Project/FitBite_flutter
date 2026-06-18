import 'package:flutter/material.dart';
import '../../Log/services/log_service.dart';

class DatePickerModal extends StatefulWidget {
  final DateTime selectedDate;
  final void Function(DateTime) onDateSelected;

  const DatePickerModal({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
  });

  static Future<void> show(
    BuildContext context, {
    required DateTime selectedDate,
    required void Function(DateTime) onDateSelected,
  }) {
    return Navigator.push(
      context,
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black54,
        barrierDismissible: true,
        pageBuilder: (_, __, ___) => DatePickerModal(
          selectedDate: selectedDate,
          onDateSelected: onDateSelected,
        ),
        transitionsBuilder: (_, anim, __, child) =>
            SlideTransition(position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(anim), child: child),
      ),
    );
  }

  @override
  State<DatePickerModal> createState() => _DatePickerModalState();
}

class _DatePickerModalState extends State<DatePickerModal> {
  static const _green = Color(0xFF8BC53F);
  static const _darkGreen = Color(0xFF8BC53F);

  final _logService = LogService();

  late DateTime _viewMonth; // month currently shown in the calendar
  late DateTime _selected;
  Set<String> _loggedDates = {}; // 'YYYY-MM-DD' strings
  bool _loadingMonth = false;

  @override
  void initState() {
    super.initState();
    _selected = widget.selectedDate;
    _viewMonth = DateTime(_selected.year, _selected.month);
    _loadMonth(_viewMonth);
  }

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _loadMonth(DateTime month) async {
    setState(() => _loadingMonth = true);
    try {
      final first = DateTime(month.year, month.month, 1);
      final last  = DateTime(month.year, month.month + 1, 0); // last day of month
      final logs  = await _logService.getLogs(startDate: first, endDate: last, limit: 31);
      final dates = <String>{};
      for (final log in logs) {
        // Only mark days with actual food content
        final mealLogs = log['meal_logs'] ?? log['meals'];
        final ingLogs  = log['ingredient_logs'] ?? log['ingredients'];
        final hasMeals       = mealLogs is List && mealLogs.isNotEmpty;
        final hasIngredients = ingLogs  is List && ingLogs.isNotEmpty;
        final totalCal  = log['total_calories'] ?? log['calories'] ?? log['totalCalories'];
        final hasCalories = totalCal is num && totalCal > 0;
        final mealCount = log['meal_count'] ?? log['mealCount'];
        final ingCount  = log['ingredient_count'] ?? log['ingredientCount'];
        final hasCounts = (mealCount is num && mealCount > 0) || (ingCount is num && ingCount > 0);
        final canVerify = mealLogs is List || ingLogs is List || totalCal != null || mealCount != null;
        if (canVerify && !hasMeals && !hasIngredients && !hasCalories && !hasCounts) continue;

        String? dateStr;
        for (final key in ['date', 'log_date', 'recorded_at', 'day']) {
          final v = log[key]?.toString();
          if (v != null && v.length >= 10) { dateStr = v.substring(0, 10); break; }
        }
        if (dateStr == null) {
          final raw = log['created_at']?.toString();
          if (raw != null && raw.length >= 10) dateStr = raw.substring(0, 10);
        }
        if (dateStr != null) dates.add(dateStr);
      }
      if (mounted) setState(() => _loggedDates = dates);
    } catch (_) {}
    if (mounted) setState(() => _loadingMonth = false);
  }

  void _prevMonth() {
    final m = DateTime(_viewMonth.year, _viewMonth.month - 1);
    setState(() => _viewMonth = m);
    _loadMonth(m);
  }

  void _nextMonth() {
    final m = DateTime(_viewMonth.year, _viewMonth.month + 1);
    setState(() => _viewMonth = m);
    _loadMonth(m);
  }

  void _goToToday() {
    final today = DateTime.now();
    widget.onDateSelected(today);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final todayStr = _fmt(today);

    return Align(
      alignment: Alignment.bottomCenter,
      child: Material(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        clipBehavior: Clip.hardEdge,
        child: Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              const SizedBox(height: 10),
              Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFE0E0E0), borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              // Title row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Select a day',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 30, height: 30,
                        decoration: const BoxDecoration(color: Color(0xFFF2F2F2), shape: BoxShape.circle),
                        child: const Icon(Icons.close, size: 16, color: Color(0xFF444444)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Track your progress by day',
                      style: TextStyle(fontSize: 13, color: Colors.grey)),
                ),
              ),
              const SizedBox(height: 14),
              // Go to Today + current display
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _goToToday,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3FFE4),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text('Go to Today',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _darkGreen)),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${_monthName(_viewMonth.month)} ${_viewMonth.year}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF444444)),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Month navigation
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: _prevMonth,
                      child: Container(
                        width: 32, height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: _green, width: 1.5),
                        ),
                        child: const Icon(Icons.chevron_left, size: 18, color: _green),
                      ),
                    ),
                    Text(
                      '${_monthName(_viewMonth.month)} ${_viewMonth.year}',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A)),
                    ),
                    GestureDetector(
                      onTap: _nextMonth,
                      child: Container(
                        width: 32, height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: _green, width: 1.5),
                        ),
                        child: const Icon(Icons.chevron_right, size: 18, color: _green),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Day-of-week headers
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                      .map((d) => Expanded(
                            child: Center(
                              child: Text(d,
                                  style: const TextStyle(
                                      fontSize: 11, fontWeight: FontWeight.w700, color: Colors.grey)),
                            ),
                          ))
                      .toList(),
                ),
              ),
              const SizedBox(height: 6),
              // Calendar grid
              if (_loadingMonth)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator(color: _green)),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: _buildCalendarGrid(today, todayStr),
                ),
              const SizedBox(height: 16),
              // Go to Selected Day button
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: GestureDetector(
                  onTap: () {
                    widget.onDateSelected(_selected);
                    Navigator.pop(context);
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1B5E08), Color(0xFF8BC53F)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1B5E08).withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 22),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Go to Selected Day',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white)),
                            Text(
                              '${_dayName(_selected.weekday)}, ${_selected.day} ${_monthName(_selected.month)} ${_selected.year}',
                              style: const TextStyle(fontSize: 12, color: Colors.white60),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCalendarGrid(DateTime today, String todayStr) {
    final firstDay = DateTime(_viewMonth.year, _viewMonth.month, 1);
    final daysInMonth = DateTime(_viewMonth.year, _viewMonth.month + 1, 0).day;
    // Monday = 1, so offset = weekday - 1
    final startOffset = firstDay.weekday - 1;

    final cells = <Widget>[];

    // Empty cells before first day
    for (int i = 0; i < startOffset; i++) {
      cells.add(const SizedBox());
    }

    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(_viewMonth.year, _viewMonth.month, day);
      final dateStr = _fmt(date);
      final isToday = dateStr == todayStr;
      final isSelected = _fmt(_selected) == dateStr;
      final hasLog = _loggedDates.contains(dateStr);
      final isFuture = date.isAfter(today);

      cells.add(GestureDetector(
        onTap: isFuture ? null : () => setState(() => _selected = date),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: isSelected ? _darkGreen : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '$day',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isToday || isSelected ? FontWeight.w800 : FontWeight.w500,
                    color: isSelected
                        ? Colors.white
                        : isFuture
                            ? const Color(0xFFCCCCCC)
                            : const Color(0xFF1A1A1A),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            if (!isFuture)
              hasLog
                  ? const Icon(Icons.check_circle, size: 16, color: _green)
                  : const Icon(Icons.local_fire_department, size: 16, color: Colors.grey)
            else
              const SizedBox(height: 16),
          ],
        ),
      ));
    }

    // Pad to complete last row
    final remainder = cells.length % 7;
    if (remainder != 0) {
      for (int i = 0; i < 7 - remainder; i++) {
        cells.add(const SizedBox());
      }
    }

    final rows = <Widget>[];
    for (int i = 0; i < cells.length; i += 7) {
      rows.add(Row(
        children: cells.sublist(i, i + 7).map((c) => Expanded(child: c)).toList(),
      ));
      rows.add(const SizedBox(height: 4));
    }

    return Column(children: rows);
  }

  String _monthName(int m) => const [
        '', 'January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December'
      ][m];

  String _dayName(int w) =>
      const ['', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][w];
}
