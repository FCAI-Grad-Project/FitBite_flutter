import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class StepIndicator extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const StepIndicator({
    super.key,
    required this.currentStep,
    required this.totalSteps,
  });

  static const Color activeColor = Color(0xFF8BC53F);
  static const Color completedColor = Color(0xFF8BC53F);
  static const Color inactiveColor = Color(0xFFE0E0E0);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(totalSteps, (index) {
        final step = index + 1;
        final isActive = step == currentStep;
        final isCompleted = step < currentStep;

        return Row(
          children: [
            _buildStep(step, isActive, isCompleted),
            if (step < totalSteps)
              Container(
                width: 24,
                height: 2,
                color: isCompleted ? completedColor : inactiveColor,
              ),
          ],
        );
      }),
    );
  }

  Widget _buildStep(int step, bool isActive, bool isCompleted) {
    Color bgColor;
    Color textColor;
    if (isActive || isCompleted) {
      bgColor = activeColor;
      textColor = Colors.white;
    } else {
      bgColor = inactiveColor;
      textColor = Colors.grey;
    }

    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
      child: Center(
        child: Text(
          '$step',
          style: TextStyle(
            color: textColor,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class CustomGradientButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const CustomGradientButton({
    super.key,
    required this.text,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFB8F568), Color(0xFF72AA12)],
        ),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: Center(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ActivityLevel extends StatefulWidget {
  final ValueChanged<int> onLevelChanged;
  final int initialLevel;

  const ActivityLevel({
    super.key,
    required this.onLevelChanged,
    this.initialLevel = 0,
  });

  @override
  State<ActivityLevel> createState() => _ActivityLevelState();
}

class _ActivityLevelState extends State<ActivityLevel> {
  static const Color primaryGreen = Color(0xFF8BC53F);

  late int _selectedIndex;

  final List<_ActivityItem> _items = [
    _ActivityItem(label: 'Sedentary', icon: Icons.chair_outlined),
    _ActivityItem(label: 'Lightly\nActive', icon: Icons.directions_walk),
    _ActivityItem(label: 'Moderately\nActive', icon: Icons.directions_run),
    _ActivityItem(label: 'Very Active', icon: Icons.fitness_center),
    _ActivityItem(label: 'Athlete', icon: Icons.emoji_events_outlined),
  ];

  final List<String> _descriptions = [
    'Little to no exercise',
    'Light exercise 1–3 days/week',
    'Moderate exercise 3–5 days/week',
    'Hard exercise 6–7 days/week',
    'Very hard exercise, physical job',
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialLevel.clamp(0, _items.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.bolt, color: primaryGreen, size: 24),
            const SizedBox(width: 8),
            const Text(
              'Activity Level',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          _descriptions[_selectedIndex],
          style: const TextStyle(fontSize: 13, color: Colors.grey),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(_items.length, (i) {
            final isSelected = i == _selectedIndex;
            return GestureDetector(
              onTap: () {
                setState(() => _selectedIndex = i);
                widget.onLevelChanged(i);
              },
              child: Column(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected
                          ? primaryGreen
                          : const Color(0xFFF0F0F0),
                    ),
                    child: Icon(
                      _items[i].icon,
                      color: isSelected ? Colors.white : Colors.grey,
                      size: 26,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: 60,
                    height: 26,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _items[i].label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          height: 1.3,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: isSelected ? primaryGreen : Colors.black54,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _ActivityItem {
  final String label;
  final IconData icon;
  const _ActivityItem({required this.label, required this.icon});
}

class RulerMeasurement extends StatefulWidget {
  final IconData icon;
  final String label;
  final double initialValue;
  final double min;
  final double max;
  final List<String> units;
  final String selectedUnit;
  final ValueChanged<double> onValueChanged;
  final ValueChanged<String> onUnitChanged;

  const RulerMeasurement({
    super.key,
    required this.icon,
    required this.label,
    required this.initialValue,
    required this.min,
    required this.max,
    required this.units,
    required this.selectedUnit,
    required this.onValueChanged,
    required this.onUnitChanged,
  });

  @override
  State<RulerMeasurement> createState() => _RulerMeasurementState();
}

class _RulerMeasurementState extends State<RulerMeasurement> {
  static const Color primaryGreen = Color(0xFF8BC53F);
  static const double pxPerUnit = 10.0;
  static const double rulerH = 58.0;
  static const double majorH = 32.0;
  static const double minorH = 16.0;
  static const double textAreaH = 13.0;
  static const double gap = 2.0;

  late double _currentValue;
  late ScrollController _sc;
  double _viewHalfWidth = 0;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.initialValue.clamp(widget.min, widget.max);
  }

  void _initController(double halfWidth) {
    if (_viewHalfWidth == halfWidth) return;
    _viewHalfWidth = halfWidth;
    final initialOffset = (_currentValue - widget.min) * pxPerUnit;
    _sc = ScrollController(initialScrollOffset: initialOffset);
    _sc.addListener(_onScroll);
  }

  void _onScroll() {
    final maxOffset = (widget.max - widget.min) * pxPerUnit;
    final offset = _sc.offset.clamp(0.0, maxOffset);
    final raw = widget.min + offset / pxPerUnit;
    final snapped = raw.clamp(widget.min, widget.max).roundToDouble();
    if (snapped != _currentValue) {
      setState(() => _currentValue = snapped);
      widget.onValueChanged(snapped);
      HapticFeedback.selectionClick();
    }
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(widget.icon, color: primaryGreen, size: 26),
            const SizedBox(width: 8),
            Text(
              widget.label,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const Spacer(),
            _buildUnitToggle(),
          ],
        ),
        const SizedBox(height: 8),
        Center(
          child: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '${_currentValue.toInt()}',
                  style: const TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    height: 1,
                  ),
                ),
                TextSpan(
                  text: widget.selectedUnit,
                  style: const TextStyle(
                    fontSize: 18,
                    color: primaryGreen,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, constraints) {
            final viewWidth = constraints.maxWidth;
            final halfWidth = viewWidth / 2;
            _initController(halfWidth);

            final totalUnits = (widget.max - widget.min).toInt();

            return Container(
              height: rulerH,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    offset: const Offset(0, 4),
                    blurRadius: 10,
                    spreadRadius: -2,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Stack(
                  children: [
                    SingleChildScrollView(
                      controller: _sc,
                      scrollDirection: Axis.horizontal,
                      physics: const ClampingScrollPhysics(),
                      child: SizedBox(
                        width: totalUnits * pxPerUnit + viewWidth,
                        height: rulerH,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: halfWidth),
                          child: CustomPaint(
                            size: Size(totalUnits * pxPerUnit, rulerH),
                            painter: _RulerPainter(
                              min: widget.min,
                              max: widget.max,
                              currentValue: _currentValue,
                              pxPerUnit: pxPerUnit,
                              primaryGreen: primaryGreen,
                              majorH: majorH,
                              minorH: minorH,
                              totalHeight: rulerH,
                              textAreaH: textAreaH,
                              gap: gap,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: halfWidth - 1,
                      top: rulerH - majorH - textAreaH - gap,
                      child: Container(
                        width: 2,
                        height: majorH,
                        decoration: BoxDecoration(
                          color: primaryGreen,
                          borderRadius: BorderRadius.circular(1),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildUnitToggle() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF0F0F0),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: widget.units.map((u) {
          final isActive = widget.selectedUnit == u;
          return GestureDetector(
            onTap: () => widget.onUnitChanged(u),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isActive ? primaryGreen : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                u,
                style: TextStyle(
                  fontSize: 13,
                  color: isActive ? Colors.white : Colors.grey,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _RulerPainter extends CustomPainter {
  final double min, max, currentValue, pxPerUnit;
  final Color primaryGreen;
  final double majorH, minorH, totalHeight, textAreaH, gap;

  _RulerPainter({
    required this.min,
    required this.max,
    required this.currentValue,
    required this.pxPerUnit,
    required this.primaryGreen,
    required this.majorH,
    required this.minorH,
    required this.totalHeight,
    required this.textAreaH,
    required this.gap,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final majorPaint = Paint()
      ..color = const Color(0xFFAAAAAA)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final minorPaint = Paint()
      ..color = const Color(0xFFD0D0D0)
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;

    final totalUnits = (max - min).toInt();
    final tickBaseY = totalHeight - textAreaH - gap;

    for (int i = 0; i <= totalUnits; i++) {
      final value = min + i;
      final isMajor = (value % 5 == 0);
      final x = i * pxPerUnit;
      final tickHt = isMajor ? majorH : minorH;
      final paint = isMajor ? majorPaint : minorPaint;

      canvas.drawLine(
        Offset(x, tickBaseY),
        Offset(x, tickBaseY - tickHt),
        paint,
      );

      if (isMajor) {
        final isSelected = value == currentValue;
        final tp = TextPainter(
          text: TextSpan(
            text: '${value.toInt()}',
            style: TextStyle(
              fontSize: 10,
              color: isSelected ? primaryGreen : const Color(0xFF999999),
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          textDirection: TextDirection.ltr,
        );
        tp.layout();
        tp.paint(canvas, Offset(x - tp.width / 2, tickBaseY + gap));
      }
    }
  }

  @override
  bool shouldRepaint(_RulerPainter old) => old.currentValue != currentValue;
}
