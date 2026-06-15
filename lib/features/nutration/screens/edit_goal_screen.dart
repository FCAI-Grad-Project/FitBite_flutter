import 'package:flutter/material.dart';
import '../services/goals_service.dart';

class EditGoalScreen extends StatefulWidget {
  final void Function(UserGoals goals) onSaved;
  const EditGoalScreen({super.key, required this.onSaved});

  @override
  State<EditGoalScreen> createState() => _EditGoalScreenState();
}

class _EditGoalScreenState extends State<EditGoalScreen> {
  static const _green = Color(0xFF8BC53F);
  static const _darkGreen = Color(0xFF6EAA2E);

  final _goalsService = GoalsService();

  bool _loading = true;
  bool _saving = false;
  bool _useGrams = true;

  double _protein = 120;
  double _carbs = 220;
  double _fats = 100;

  UserGoals? _existingGoals;

  static const double _step = 5;

  // Recommended values populated from the recalculate API
  double _recProtein = 150;
  double _recCarbs   = 225;
  double _recFats    =  65;
  bool _resetting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // Run both in parallel
    final results = await Future.wait([
      _goalsService.getGoals(),
      _goalsService.recalculateGoals(),
    ]);
    if (!mounted) return;
    final goals = results[0];
    final rec   = results[1];
    setState(() {
      _existingGoals = goals;
      if (rec != null) {
        _recProtein = rec.proteinGoal ?? _recProtein;
        _recCarbs   = rec.carbGoal   ?? _recCarbs;
        _recFats    = rec.fatGoal    ?? _recFats;
      }
      _protein = goals?.proteinGoal ?? _recProtein;
      _carbs   = goals?.carbGoal   ?? _recCarbs;
      _fats    = goals?.fatGoal    ?? _recFats;
      _loading = false;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final goals = UserGoals(
      goalType: _existingGoals?.goalType ?? 'MAINTAIN',
      targetWeight: _existingGoals?.targetWeight,
      dietaryType: _existingGoals?.dietaryType,
      proteinGoal: _protein,
      carbGoal: _carbs,
      fatGoal: _fats,
    );
    final saved = await _goalsService.updateGoals(goals);
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved != null) {
      widget.onSaved(saved);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Goals updated'),
        backgroundColor: _green,
        duration: Duration(seconds: 2),
      ));
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Failed to update goals. Please try again.'),
        backgroundColor: Colors.red,
      ));
    }
  }

  Future<void> _resetToRecommended() async {
    setState(() => _resetting = true);
    final rec = await _goalsService.recalculateGoals();
    if (!mounted) return;
    setState(() {
      _resetting = false;
      if (rec != null) {
        _recProtein = rec.proteinGoal ?? _recProtein;
        _recCarbs   = rec.carbGoal   ?? _recCarbs;
        _recFats    = rec.fatGoal    ?? _recFats;
        _protein    = _recProtein;
        _carbs      = _recCarbs;
        _fats       = _recFats;
      }
    });
  }

  double get _total => _protein + _carbs + _fats;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back, color: Color(0xFF1A1A1A), size: 22),
              ),
              TextButton(
                onPressed: _saving ? null : _save,
                child: Text(
                  'Save',
                  style: TextStyle(
                    color: _saving ? Colors.grey : _green,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _green))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Set Your Macronutrient Goals',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Adjust your daily macronutrient targets\nto match your goals.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF888888),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildToggle(),
                  const SizedBox(height: 20),
                  _buildMacroCard(
                    label: 'Protein',
                    description: 'Build & repair muscle',
                    iconColor: const Color(0xFF4CAF50),
                    iconBgColor: const Color(0xFFE8F5E9),
                    icon: Icons.egg_alt,
                    value: _protein,
                    recommended: _recProtein,
                    min: 50,
                    max: 300,
                    onDecrease: () => setState(() => _protein = (_protein - _step).clamp(50, 300)),
                    onIncrease: () => setState(() => _protein = (_protein + _step).clamp(50, 300)),
                  ),
                  const SizedBox(height: 12),
                  _buildMacroCard(
                    label: 'Carbs',
                    description: 'Fuel for your body & brain',
                    iconColor: const Color(0xFFFF9800),
                    iconBgColor: const Color(0xFFFFF3E0),
                    icon: Icons.bakery_dining,
                    value: _carbs,
                    recommended: _recCarbs,
                    min: 50,
                    max: 500,
                    onDecrease: () => setState(() => _carbs = (_carbs - _step).clamp(50, 500)),
                    onIncrease: () => setState(() => _carbs = (_carbs + _step).clamp(50, 500)),
                  ),
                  const SizedBox(height: 12),
                  _buildMacroCard(
                    label: 'Fats',
                    description: 'Support hormones & overall health',
                    iconColor: const Color(0xFF9C27B0),
                    iconBgColor: const Color(0xFFF3E5F5),
                    icon: Icons.water_drop,
                    value: _fats,
                    recommended: _recFats,
                    min: 20,
                    max: 200,
                    onDecrease: () => setState(() => _fats = (_fats - _step).clamp(20, 200)),
                    onIncrease: () => setState(() => _fats = (_fats + _step).clamp(20, 200)),
                  ),
                  const SizedBox(height: 20),
                  _buildDailyTotal(),
                  const SizedBox(height: 24),
                  _buildResetButton(),
                ],
              ),
            ),
    );
  }

  Widget _buildToggle() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEEEEEE),
        borderRadius: BorderRadius.circular(30),
      ),
      padding: const EdgeInsets.all(3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _toggleOption('Grams', _useGrams, () => setState(() => _useGrams = true)),
          _toggleOption('Percentage', !_useGrams, () => setState(() => _useGrams = false)),
        ],
      ),
    );
  }

  Widget _toggleOption(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? _green : Colors.transparent,
          borderRadius: BorderRadius.circular(27),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : const Color(0xFF888888),
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildMacroCard({
    required String label,
    required String description,
    required Color iconColor,
    required Color iconBgColor,
    required IconData icon,
    required double value,
    required double recommended,
    required double min,
    required double max,
    required VoidCallback onDecrease,
    required VoidCallback onIncrease,
  }) {
    final displayValue = _useGrams ? '${value.toInt()}g' : '${_toPercent(value)}%';
    final recDisplay = _useGrams
        ? 'Recommended ${recommended.toInt()}g'
        : 'Recommended ${_toPercent(recommended)}%';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── TOP: icon + name + description ──
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: iconBgColor, shape: BoxShape.circle),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF888888),
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          // ── BOTTOM: fixed-width columns so buttons stay aligned across all cards ──
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Fixed: minus button + min label
              SizedBox(
                width: 46,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _circleButton(Icons.remove, onDecrease),
                    const SizedBox(height: 5),
                    Text(
                      '${min.toInt()}g',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11, color: Color(0xFF888888)),
                    ),
                  ],
                ),
              ),
              // Fixed: value + recommended (wide enough for any number)
              SizedBox(
                width: 150,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      displayValue,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    Text(
                      recDisplay,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: _green,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              // Fixed: plus button + max label
              SizedBox(
                width: 46,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _circleButton(Icons.add, onIncrease),
                    const SizedBox(height: 5),
                    Text(
                      '${max.toInt()}g',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11, color: Color(0xFF888888)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _circleButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: _green, width: 1.5),
        ),
        child: Icon(icon, color: _green, size: 18),
      ),
    );
  }

  Widget _buildDailyTotal() {
    final total = _total.toInt();
    final proteinPct = _total > 0 ? (_protein / _total * 100).round() : 0;
    final carbsPct = _total > 0 ? (_carbs / _total * 100).round() : 0;
    final fatsPct = _total > 0 ? (_fats / _total * 100).round() : 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Daily Total',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              Text(
                '${total}g',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _macroStat(const Color(0xFF8BC53F), 'PROTEIN', '${_protein.toInt()}g', '$proteinPct%'),
              _macroStat(const Color(0xFFFF9800), 'CARBS', '${_carbs.toInt()}g', '$carbsPct%'),
              _macroStat(const Color(0xFF9C27B0), 'FATS', '${_fats.toInt()}g', '$fatsPct%'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macroStat(Color color, String label, String grams, String pct) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 5),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                color: Color(0xFF888888),
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              grams,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1A1A),
              ),
            ),
            Text(
              pct,
              style: const TextStyle(fontSize: 11, color: Color(0xFF888888)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildResetButton() {
    return GestureDetector(
      onTap: _resetting ? null : _resetToRecommended,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_darkGreen, _green],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: _resetting
            ? const Center(
                child: SizedBox(
                  width: 22, height: 22,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                ),
              )
            : const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.refresh, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text(
              'Reset to Recommended',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _toPercent(double grams) {
    if (_total == 0) return 0;
    return (grams / _total * 100).round();
  }
}
