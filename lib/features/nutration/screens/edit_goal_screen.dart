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
  static const _lightGreen = Color(0xFFE8F5E9);

  final _goalsService = GoalsService();
  final _targetWeightCtrl = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  String _goalType = 'MAINTAIN';
  String _dietaryType = 'BALANCED';

  static const _goalTypes = [
    ('LOSE_WEIGHT',     'Lose Weight'),
    ('MAINTAIN',        'Maintain Weight'),
    ('GAIN_MUSCLE',     'Gain Muscle'),
    ('IMPROVE_FITNESS', 'Improve Fitness'),
  ];

  static const _dietaryTypes = [
    ('BALANCED',      'Balanced'),
    ('LOW_CARB',      'Low Carb'),
    ('HIGH_PROTEIN',  'High Protein'),
    ('VEGETARIAN',    'Vegetarian'),
    ('VEGAN',         'Vegan'),
    ('KETO',          'Keto'),
    ('MEDITERRANEAN', 'Mediterranean'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _targetWeightCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final goals = await _goalsService.getGoals();
    if (!mounted) return;
    setState(() {
      if (goals != null) {
        _goalType = goals.goalType;
        _dietaryType = goals.dietaryType ?? 'BALANCED';
        _targetWeightCtrl.text =
            goals.targetWeight != null ? goals.targetWeight!.toStringAsFixed(1) : '';
      }
      _loading = false;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final targetWeight = double.tryParse(_targetWeightCtrl.text);
    final goals = UserGoals(
      goalType:     _goalType,
      targetWeight: targetWeight,
      dietaryType:  _dietaryType,
    );
    final saved = await _goalsService.updateGoals(goals);
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved != null) {
      widget.onSaved(saved);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Goal updated'),
        backgroundColor: _green,
        duration: Duration(seconds: 2),
      ));
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Failed to update goal. Please try again.'),
        backgroundColor: Colors.red,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: const BoxDecoration(color: Color(0xFFF2F2F2), shape: BoxShape.circle),
            child: const Icon(Icons.chevron_left, color: Color(0xFF1A1A1A)),
          ),
        ),
        title: const Text('Edit Goal',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _green))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionLabel('FITNESS GOAL'),
                  const SizedBox(height: 10),
                  _goalTypeGrid(),
                  const SizedBox(height: 24),
                  _sectionLabel('TARGET WEIGHT'),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _targetWeightCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      hintText: 'e.g. 70.0',
                      suffixText: 'kg',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: _green, width: 2),
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8FBF8),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _sectionLabel('DIETARY PREFERENCE'),
                  const SizedBox(height: 10),
                  _dietaryGrid(),
                  const SizedBox(height: 36),
                  GestureDetector(
                    onTap: _saving ? null : _save,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        gradient: _saving
                            ? null
                            : const LinearGradient(
                                colors: [Color(0xFF6EAA2E), Color(0xFF8BC53F)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                        color: _saving ? Colors.grey.shade300 : null,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: _saving ? null : [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 8, offset: const Offset(0, 3)),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: _saving
                          ? const SizedBox(
                              width: 20, height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Text('Save Goal',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _sectionLabel(String text) => Text(text,
      style: const TextStyle(
          fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF888888), letterSpacing: 0.8));

  Widget _goalTypeGrid() {
    return GridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.8,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: _goalTypes.map((g) {
        final selected = _goalType == g.$1;
        return GestureDetector(
          onTap: () => setState(() => _goalType = g.$1),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: selected ? _green : const Color(0xFFF8FBF8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: selected ? _green : const Color(0xFFE0E0E0)),
            ),
            alignment: Alignment.center,
            child: Text(g.$2,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : const Color(0xFF444444))),
          ),
        );
      }).toList(),
    );
  }

  Widget _dietaryGrid() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: _dietaryTypes.map((d) {
        final selected = _dietaryType == d.$1;
        return GestureDetector(
          onTap: () => setState(() => _dietaryType = d.$1),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? _lightGreen : const Color(0xFFF8FBF8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: selected ? _green : const Color(0xFFE0E0E0)),
            ),
            child: Text(d.$2,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? _green : const Color(0xFF444444))),
          ),
        );
      }).toList(),
    );
  }
}
