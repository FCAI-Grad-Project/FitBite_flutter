import 'package:flutter/material.dart';
import '../models/onboarding_model.dart';
import '../themes/onboarding_theme.dart';
import '../widgets/onboarding_widgets.dart';

// ─── S1: Primary Goal ─────────────────────────────────────────────────────────

class GoalScreen extends StatelessWidget {
  final String? selected;
  final ValueChanged<String> onSelect;

  const GoalScreen({super.key, this.selected, required this.onSelect});

  static const _options = [
    SelectOption(
        value: 'lose',
        emoji: '📅',
        label: 'Lose weight',
        subtitle: 'Reduce body fat sustainably'),
    SelectOption(
        value: 'maintain',
        emoji: '⚖️',
        label: 'Maintain weight',
        subtitle: 'Improve body composition'),
    SelectOption(
        value: 'muscle',
        emoji: '💪',
        label: 'Build muscle',
        subtitle: 'Gain strength and size'),
    SelectOption(
        value: 'athletic',
        emoji: '🏃',
        label: 'Athletic performance',
        subtitle: 'Endurance, speed, sport-specific'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenHeader(
          badge: 'Step 1 — Goal',
          title: "What's your primary goal?",
          subtitle:
          "Your entire plan is built around this. Be honest — there's no wrong answer.",
        ),
        ...List.generate(
          _options.length,
              (i) => Padding(
            padding: EdgeInsets.only(bottom: i < _options.length - 1 ? 7 : 0),
            child: SelectOptionCard(
              emoji: _options[i].emoji,
              label: _options[i].label,
              subtitle: _options[i].subtitle,
              selected: selected == _options[i].value,
              onTap: () => onSelect(_options[i].value),
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

// ─── S2: Goal Details ─────────────────────────────────────────────────────────

class GoalDetailsScreen extends StatefulWidget {
  final double? targetWeight;
  final String? pace;
  final ValueChanged<double?> onWeightChange;
  final ValueChanged<String> onPaceSelect;

  const GoalDetailsScreen({
    super.key,
    this.targetWeight,
    this.pace,
    required this.onWeightChange,
    required this.onPaceSelect,
  });

  static const _paceOptions = [
    SelectOption(
        value: 'relaxed',
        emoji: '🐢',
        label: 'Relaxed',
        subtitle: 'Slow and sustainable, minimal sacrifice'),
    SelectOption(
        value: 'balanced',
        emoji: '🎯',
        label: 'Balanced',
        subtitle: 'Steady progress, recommended for most'),
    SelectOption(
        value: 'aggressive',
        emoji: '🔥',
        label: 'Aggressive',
        subtitle: 'Fast results, requires high commitment'),
  ];

  @override
  State<GoalDetailsScreen> createState() => _GoalDetailsScreenState();
}

class _GoalDetailsScreenState extends State<GoalDetailsScreen> {
  late final TextEditingController _weightCtrl;

  @override
  void initState() {
    super.initState();
    _weightCtrl = TextEditingController(
        text: widget.targetWeight?.toString() ?? '');
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenHeader(
          badge: 'Step 2 — Goal details',
          title: "Let's set your targets",
          subtitle: "We'll use these to calculate your personalised calorie plan.",
        ),
        const QuestionLabel(text: 'What is your dream target weight?'),
        LabeledTextField(
          placeholder: 'Enter your target weight...',
          keyboardType: TextInputType.number,
          unit: 'kg',
          controller: _weightCtrl,
          onChanged: (v) => widget.onWeightChange(double.tryParse(v)),
        ),
        const QuestionLabel(text: 'How fast do you want to reach it?'),
        ...List.generate(
          GoalDetailsScreen._paceOptions.length,
              (i) {
            final opt = GoalDetailsScreen._paceOptions[i];
            return Padding(
              padding: EdgeInsets.only(
                  bottom: i < GoalDetailsScreen._paceOptions.length - 1 ? 7 : 0),
              child: SelectOptionCard(
                emoji: opt.emoji,
                label: opt.label,
                subtitle: opt.subtitle,
                selected: widget.pace == opt.value,
                onTap: () => widget.onPaceSelect(opt.value),
              ),
            );
          },
        ),
        if (widget.pace == 'aggressive') ...[
          const SizedBox(height: 8),
          const WarningBox(
            text:
            'Losing weight too quickly can cause muscle loss and nutritional deficiencies. We strongly recommend consulting a healthcare professional before choosing this pace.',
            icon: '⚠️',
          ),
        ],
        const SizedBox(height: 12),
      ],
    );
  }
}

// ─── S3: Physical Profile ─────────────────────────────────────────────────────

class PhysicalProfileScreen extends StatefulWidget {
  final OnboardingData data;
  final VoidCallback onDataChanged;

  const PhysicalProfileScreen(
      {super.key, required this.data, required this.onDataChanged});

  @override
  State<PhysicalProfileScreen> createState() => _PhysicalProfileScreenState();
}

class _PhysicalProfileScreenState extends State<PhysicalProfileScreen> {
  late final TextEditingController _heightCtrl;
  late final TextEditingController _weightCtrl;

  final List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  @override
  void initState() {
    super.initState();
    _heightCtrl =
        TextEditingController(text: widget.data.heightCm?.toString() ?? '');
    _weightCtrl =
        TextEditingController(text: widget.data.currentWeight?.toString() ?? '');
  }

  @override
  void dispose() {
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final currentYear = DateTime.now().year;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenHeader(
          badge: 'Step 3 — Physical profile',
          title: 'Tell us about your body',
          subtitle:
          'Used to calculate your precise calorie and macro needs.',
        ),
        const QuestionLabel(text: 'How tall are you?'),
        LabeledTextField(
          placeholder: 'Enter your height in cm...',
          keyboardType: TextInputType.number,
          unit: 'cm',
          controller: _heightCtrl,
          onChanged: (v) {
            widget.data.heightCm = double.tryParse(v);
            widget.onDataChanged();
          },
        ),
        const QuestionLabel(text: 'What is your current weight?'),
        LabeledTextField(
          placeholder: 'Enter your current weight...',
          keyboardType: TextInputType.number,
          unit: 'kg',
          controller: _weightCtrl,
          onChanged: (v) {
            widget.data.currentWeight = double.tryParse(v);
            widget.onDataChanged();
          },
        ),
        const QuestionLabel(text: 'What is your date of birth?'),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: _DropdownField<int?>(
                hint: 'Month',
                value: widget.data.dobMonth,
                items: List.generate(
                  12,
                      (i) => DropdownMenuItem(
                      value: i + 1, child: Text(_months[i])),
                ),
                onChanged: (v) {
                  setState(() => widget.data.dobMonth = v);
                  widget.onDataChanged();
                },
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: _DropdownField<int?>(
                hint: 'Day',
                value: widget.data.dobDay,
                items: List.generate(
                  31,
                      (i) => DropdownMenuItem(
                      value: i + 1, child: Text('${i + 1}')),
                ),
                onChanged: (v) {
                  setState(() => widget.data.dobDay = v);
                  widget.onDataChanged();
                },
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: _DropdownField<int?>(
                hint: 'Year',
                value: widget.data.dobYear,
                items: List.generate(
                  91,
                      (i) => DropdownMenuItem(
                      value: currentYear - i,
                      child: Text('${currentYear - i}')),
                ),
                onChanged: (v) {
                  setState(() => widget.data.dobYear = v);
                  widget.onDataChanged();
                },
              ),
            ),
          ],
        ),
        const QuestionLabel(text: 'What is your biological sex?'),
        Row(
          children: [
            SexButton(
              label: '♂ Male',
              selected: widget.data.biologicalSex == 'male',
              onTap: () => setState(() {
                widget.data.biologicalSex = 'male';
                widget.onDataChanged();
              }),
            ),
            const SizedBox(width: 6),
            SexButton(
              label: '♀ Female',
              selected: widget.data.biologicalSex == 'female',
              onTap: () => setState(() {
                widget.data.biologicalSex = 'female';
                widget.onDataChanged();
              }),
            ),
          ],
        ),
        const QuestionLabel(text: 'Upload a body photo for body fat estimation'),
        _BodyPhotoUpload(
          imagePath: widget.data.bodyPhotoPath,
          onImageSelected: (path) {
            setState(() => widget.data.bodyPhotoPath = path);
            widget.onDataChanged();
          },
        ),
        const SizedBox(height: 8),
        _PhotoGuidelines(),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _DropdownField<T> extends StatelessWidget {
  final String hint;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _DropdownField({
    required this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border.all(color: cs.outline, width: 0.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          hint: Text(hint,
              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
          isExpanded: true,
          items: items,
          onChanged: onChanged,
          style: TextStyle(fontSize: 13, color: cs.onSurface, fontFamily: 'DM Sans'),
          dropdownColor: cs.surface,
        ),
      ),
    );
  }
}

class _BodyPhotoUpload extends StatelessWidget {
  final String? imagePath;
  final ValueChanged<String?> onImageSelected;

  const _BodyPhotoUpload({this.imagePath, required this.onImageSelected});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
        decoration: BoxDecoration(
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 1.5,
            style: BorderStyle.solid,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            const Text('📷', style: TextStyle(fontSize: 28)),
            const SizedBox(height: 8),
            Text('Tap to upload a photo',
                style: AppTextStyles.optionLabel(context)),
            const SizedBox(height: 4),
            Text('Front-facing, standing straight',
                style: AppTextStyles.optionSubtitle(context)),
          ],
        ),
      ),
    );
  }
}

class _PhotoGuidelines extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const guidelines = [
      'Wear fitted sportswear or athletic clothing',
      'Stand against a plain, well-lit background',
      'Arms slightly away from your body',
      'Your photo is processed locally and never shared',
      'It is deleted automatically after analysis',
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('🔒 Photo guidelines & privacy',
              style: AppTextStyles.optionLabel(context)),
          const SizedBox(height: 4),
          ...guidelines.map(
                (g) => Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•  ',
                      style:
                      TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
                  Expanded(
                    child: Text(g,
                        style: AppTextStyles.optionSubtitle(context)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── S4: Activity Level ───────────────────────────────────────────────────────

class ActivityLevelScreen extends StatelessWidget {
  final String? selected;
  final ValueChanged<String> onSelect;

  const ActivityLevelScreen(
      {super.key, this.selected, required this.onSelect});

  static const _options = [
    SelectOption(
        value: 'sed',
        emoji: '🛋',
        label: 'Sedentary',
        subtitle: 'Desk job, little or no exercise'),
    SelectOption(
        value: 'light',
        emoji: '🚶',
        label: 'Lightly active',
        subtitle: 'Light exercise 1–2 times/week'),
    SelectOption(
        value: 'mod',
        emoji: '🏋',
        label: 'Moderately active',
        subtitle: 'Active day, exercise 3–5 times/week'),
    SelectOption(
        value: 'very',
        emoji: '🏅',
        label: 'Very active',
        subtitle: 'Intense training 6–7 times/week'),
    SelectOption(
        value: 'extra',
        emoji: '⚡',
        label: 'Extra active',
        subtitle: 'Pro athlete or heavy manual labor'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenHeader(
          badge: 'Step 4 — Activity level',
          title: 'How active is your daily life?',
          subtitle:
          'Be realistic — this sets your TDEE multiplier and calorie target.',
        ),
        ...List.generate(
          _options.length,
              (i) => Padding(
            padding:
            EdgeInsets.only(bottom: i < _options.length - 1 ? 7 : 0),
            child: SelectOptionCard(
              emoji: _options[i].emoji,
              label: _options[i].label,
              subtitle: _options[i].subtitle,
              selected: selected == _options[i].value,
              onTap: () => onSelect(_options[i].value),
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

// ─── S5: Diet Type ────────────────────────────────────────────────────────────

class DietTypeScreen extends StatelessWidget {
  final String? selected;
  final ValueChanged<String> onSelect;

  const DietTypeScreen({super.key, this.selected, required this.onSelect});

  static const _options = [
    SelectOption(
        value: 'classic',
        emoji: '🍕',
        label: 'Classic — anything goes',
        subtitle: 'Flexible, no restrictions'),
    SelectOption(
        value: 'lowcal',
        emoji: '📅',
        label: 'Low calorie',
        subtitle: 'General calorie reduction'),
    SelectOption(
        value: 'highprot',
        emoji: '🥩',
        label: 'High protein',
        subtitle: '30–40% protein for muscle'),
    SelectOption(
        value: 'keto',
        emoji: '🥑',
        label: 'Keto / Low carb',
        subtitle: 'High fat, under 50g carbs/day'),
    SelectOption(
        value: 'if',
        emoji: '⏰',
        label: 'Intermittent fasting',
        subtitle: '16:8, 5:2 or other protocol'),
    SelectOption(
        value: 'med',
        emoji: '🥗',
        label: 'Mediterranean',
        subtitle: 'Olive oil, fish, whole grains'),
    SelectOption(
        value: 'dash',
        emoji: '❤️',
        label: 'DASH diet',
        subtitle: 'Heart-healthy, lower sodium'),
    SelectOption(
        value: 'paleo',
        emoji: '🦣',
        label: 'Paleo',
        subtitle: 'Whole foods, no grains or dairy'),
    SelectOption(
        value: 'veg',
        emoji: '🥦',
        label: 'Vegetarian',
        subtitle: 'No meat or fish'),
    SelectOption(
        value: 'vegan',
        emoji: '🌿',
        label: 'Vegan',
        subtitle: 'No animal products at all'),
    SelectOption(
        value: 'pesc',
        emoji: '🐠',
        label: 'Pescatarian',
        subtitle: 'Fish only, no other meat'),
    SelectOption(
        value: 'diabetic',
        emoji: '💉',
        label: 'Diabetic-friendly',
        subtitle: 'Blood sugar management'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenHeader(
          badge: 'Step 5 — Diet type',
          title: "What's your eating style?",
          subtitle:
          "We'll tailor all meal suggestions and macro ratios to match.",
        ),
        ...List.generate(
          _options.length,
              (i) => Padding(
            padding:
            EdgeInsets.only(bottom: i < _options.length - 1 ? 7 : 0),
            child: SelectOptionCard(
              emoji: _options[i].emoji,
              label: _options[i].label,
              subtitle: _options[i].subtitle,
              selected: selected == _options[i].value,
              onTap: () => onSelect(_options[i].value),
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

// ─── S6: Allergies ────────────────────────────────────────────────────────────

class AllergiesScreen extends StatelessWidget {
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  const AllergiesScreen(
      {super.key, required this.selected, required this.onToggle});

  static const _tags = [
    TagOption(value: 'dairy', emoji: '🧈', label: 'Dairy'),
    TagOption(value: 'lactose', emoji: '🥛', label: 'Lactose'),
    TagOption(value: 'gluten', emoji: '🌾', label: 'Gluten'),
    TagOption(value: 'wheat', emoji: '🍞', label: 'Wheat'),
    TagOption(value: 'nuts', emoji: '🌰', label: 'Tree nuts'),
    TagOption(value: 'peanuts', emoji: '🥜', label: 'Peanuts'),
    TagOption(value: 'shellfish', emoji: '🦐', label: 'Shellfish'),
    TagOption(value: 'fish', emoji: '🐠', label: 'Fish'),
    TagOption(value: 'eggs', emoji: '🥚', label: 'Eggs'),
    TagOption(value: 'soy', emoji: '🫘', label: 'Soy'),
    TagOption(value: 'sesame', emoji: '🌿', label: 'Sesame'),
    TagOption(value: 'fructose', emoji: '🍓', label: 'Fructose'),
    TagOption(value: 'sulfites', emoji: '🍷', label: 'Sulfites'),
    TagOption(value: 'msg', emoji: '🧂', label: 'MSG'),
    TagOption(value: 'corn', emoji: '🌽', label: 'Corn'),
    TagOption(value: 'none', emoji: '✓', label: 'None', isNone: true),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenHeader(
          badge: 'Step 6 — Allergies',
          title: 'Any foods to avoid?',
          subtitle:
          "We'll completely remove these from all your meal recommendations.",
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _tags
              .map((t) => TagChip(
            emoji: t.emoji,
            label: t.label,
            selected: selected.contains(t.value),
            onTap: () => onToggle(t.value),
          ))
              .toList(),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

// ─── S7: Chronic Conditions ───────────────────────────────────────────────────

class ConditionsScreen extends StatelessWidget {
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  const ConditionsScreen(
      {super.key, required this.selected, required this.onToggle});

  static const _tags = [
    TagOption(value: 't1d', emoji: '💉', label: 'Type 1 diabetes'),
    TagOption(value: 't2d', emoji: '💉', label: 'Type 2 diabetes'),
    TagOption(value: 'pre', emoji: '⚠️', label: 'Pre-diabetes'),
    TagOption(value: 'htn', emoji: '❤️', label: 'Hypertension'),
    TagOption(value: 'lowbp', emoji: '💙', label: 'Low blood pressure'),
    TagOption(value: 'chol', emoji: '🩺', label: 'High cholesterol'),
    TagOption(value: 'hypo', emoji: '🌿', label: 'Hypothyroidism'),
    TagOption(value: 'hyper', emoji: '⬆️', label: 'Hyperthyroidism'),
    TagOption(value: 'pcos', emoji: '⚕️', label: 'PCOS'),
    TagOption(value: 'ibs', emoji: '🔄', label: 'IBS'),
    TagOption(value: 'crohn', emoji: '🔴', label: "Crohn's / Colitis"),
    TagOption(value: 'celiac', emoji: '🚫', label: 'Celiac disease'),
    TagOption(value: 'heart', emoji: '🫀', label: 'Heart disease'),
    TagOption(value: 'kidney', emoji: '🫘', label: 'Kidney disease'),
    TagOption(value: 'liver', emoji: '🌰', label: 'Liver disease'),
    TagOption(value: 'asthma', emoji: '💨', label: 'Asthma'),
    TagOption(value: 'anemia', emoji: '🔴', label: 'Anemia'),
    TagOption(value: 'osteo', emoji: '🦴', label: 'Osteoporosis'),
    TagOption(value: 'arthritis', emoji: '🦵', label: 'Arthritis'),
    TagOption(value: 'gout', emoji: '🔥', label: 'Gout'),
    TagOption(value: 'none', emoji: '✓', label: 'None', isNone: true),
  ];

  bool get _hasConditions =>
      selected.isNotEmpty && !selected.contains('none');

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenHeader(
          badge: 'Step 7 — Health conditions',
          title: 'Any chronic conditions?',
          subtitle:
          'Your plan will be safely adapted around any conditions you select.',
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _tags
              .map((t) => TagChip(
            emoji: t.emoji,
            label: t.label,
            selected: selected.contains(t.value),
            onTap: () => onToggle(t.value),
          ))
              .toList(),
        ),
        if (_hasConditions) ...[
          const SizedBox(height: 10),
          const WarningBox(
            text:
            'Your plan will be adapted for your condition. We recommend consulting your doctor before major dietary changes.',
            icon: '⚕️',
          ),
        ],
        const SizedBox(height: 12),
      ],
    );
  }
}

// ─── S8: Nutrition & Cooking ──────────────────────────────────────────────────

class NutritionCookingScreen extends StatelessWidget {
  final String? cookingSkill;
  final String? mealPrepTime;
  final ValueChanged<String> onSkillSelect;
  final ValueChanged<String> onPrepSelect;

  const NutritionCookingScreen({
    super.key,
    this.cookingSkill,
    this.mealPrepTime,
    required this.onSkillSelect,
    required this.onPrepSelect,
  });

  static const _skillOptions = [
    SelectOption(
        value: 'beg',
        emoji: '🔥',
        label: '"I burn water"',
        subtitle: 'Beginner — simple recipes only'),
    SelectOption(
        value: 'mid',
        emoji: '🍳',
        label: '"I can follow a recipe"',
        subtitle: 'Intermediate — comfortable in the kitchen'),
    SelectOption(
        value: 'adv',
        emoji: '👨‍🍳',
        label: '"Master Chef"',
        subtitle: 'Advanced — I love cooking and experimenting'),
  ];

  static const _prepOptions = [
    SelectOption(
        value: '15',
        emoji: '⚡',
        label: 'Under 15 mins',
        subtitle: 'Quick grab-and-go meals'),
    SelectOption(
        value: '30',
        emoji: '🕐',
        label: '30 minutes',
        subtitle: 'Moderate effort, balanced meals'),
    SelectOption(
        value: '60',
        emoji: '🍽',
        label: '60+ mins',
        subtitle: 'Full meal prep sessions'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenHeader(
          badge: 'Step 8 — Nutrition & cooking',
          title: 'How do you eat and cook?',
          subtitle: "Helps us suggest meals that actually fit your lifestyle.",
        ),
        const QuestionLabel(text: 'What is your cooking skill level?'),
        ..._skillOptions.asMap().entries.map((e) => Padding(
          padding: EdgeInsets.only(
              bottom: e.key < _skillOptions.length - 1 ? 7 : 0),
          child: SelectOptionCard(
            emoji: e.value.emoji,
            label: e.value.label,
            subtitle: e.value.subtitle,
            selected: cookingSkill == e.value.value,
            onTap: () => onSkillSelect(e.value.value),
          ),
        )),
        const QuestionLabel(
            text: 'How much time can you spend on meal prep per day?'),
        ..._prepOptions.asMap().entries.map((e) => Padding(
          padding: EdgeInsets.only(
              bottom: e.key < _prepOptions.length - 1 ? 7 : 0),
          child: SelectOptionCard(
            emoji: e.value.emoji,
            label: e.value.label,
            subtitle: e.value.subtitle,
            selected: mealPrepTime == e.value.value,
            onTap: () => onPrepSelect(e.value.value),
          ),
        )),
        const SizedBox(height: 12),
      ],
    );
  }
}

// ─── S9: Motivation & Connect ─────────────────────────────────────────────────

class MotivationConnectScreen extends StatelessWidget {
  final String? motivation;
  final String? healthConnection;
  final ValueChanged<String> onMotivationSelect;
  final ValueChanged<String> onConnectionSelect;

  const MotivationConnectScreen({
    super.key,
    this.motivation,
    this.healthConnection,
    required this.onMotivationSelect,
    required this.onConnectionSelect,
  });

  static const _motOptions = [
    SelectOption(
        value: 'health',
        emoji: '❤️',
        label: 'Health & longevity',
        subtitle: 'Live longer, feel better',
        centerLayout: true),
    SelectOption(
        value: 'looks',
        emoji: '🪞',
        label: 'Aesthetics',
        subtitle: 'Look & feel great',
        centerLayout: true),
    SelectOption(
        value: 'strength',
        emoji: '🏹',
        label: 'Strength gains',
        subtitle: 'Get stronger, lift more',
        centerLayout: true),
    SelectOption(
        value: 'mental',
        emoji: '🧠',
        label: 'Mental clarity',
        subtitle: 'Focus & stress relief',
        centerLayout: true),
  ];

  static final _connectors = [
    _ConnectorData(
        value: 'apple',
        emoji: '🍎',
        name: 'Apple Health',
        subtitle: 'Steps, heart rate, sleep & workouts',
        bg: const Color(0xFFfff0f0)),
    _ConnectorData(
        value: 'google',
        emoji: '📊',
        name: 'Google Fit',
        subtitle: 'Activity, calories, heart points',
        bg: const Color(0xFFf0f4ff)),
    _ConnectorData(
        value: 'fitbit',
        emoji: '💙',
        name: 'Fitbit',
        subtitle: 'Detailed fitness & sleep data',
        bg: const Color(0xFFe8f8f0)),
    _ConnectorData(
        value: 'garmin',
        emoji: '⌛',
        name: 'Garmin Connect',
        subtitle: 'GPS, HRV & advanced metrics',
        bg: const Color(0xFFfff8e0)),
    _ConnectorData(
        value: 'skip',
        emoji: '⏬',
        name: 'Skip for now',
        subtitle: 'Connect later in settings',
        bg: const Color(0xFFf5f5f7)),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ScreenHeader(
          badge: 'Step 9 — Motivation & data',
          title: 'Almost there!',
          subtitle:
          'Helps us send the right nudges and keep you on track.',
        ),
        const QuestionLabel(text: 'What motivates you most?'),
        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 7,
          mainAxisSpacing: 7,
          childAspectRatio: 1.1,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: _motOptions
              .map((o) => SelectOptionCard(
            emoji: o.emoji,
            label: o.label,
            subtitle: o.subtitle,
            selected: motivation == o.value,
            centerLayout: true,
            onTap: () => onMotivationSelect(o.value),
          ))
              .toList(),
        ),
        const QuestionLabel(text: 'Connect your health data'),
        ..._connectors.map((c) => ConnectorCard(
          emoji: c.emoji,
          name: c.name,
          subtitle: c.subtitle,
          logoBackground: c.bg,
          selected: healthConnection == c.value,
          onTap: () => onConnectionSelect(c.value),
        )),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _ConnectorData {
  final String value, emoji, name, subtitle;
  final Color bg;
  const _ConnectorData(
      {required this.value,
        required this.emoji,
        required this.name,
        required this.subtitle,
        required this.bg});
}

// ─── S10: Done ────────────────────────────────────────────────────────────────

class DoneScreen extends StatelessWidget {
  final VoidCallback onSeePlan;

  const DoneScreen({super.key, required this.onSeePlan});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 16),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: cs.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text('✅', style: TextStyle(fontSize: 26)),
            ),
          ),
          const SizedBox(height: 14),
          Text('Your plan is ready!',
              style: AppTextStyles.doneTitle(context)),
          const SizedBox(height: 6),
          Text(
            "We've built a personalised fitness and nutrition plan based on your full profile. Welcome aboard.",
            style: AppTextStyles.doneSubtitle(context),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: onSeePlan,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'See my plan ↗',
                textAlign: TextAlign.center,
                style: AppTextStyles.navButton(context)
                    .copyWith(color: Colors.white, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
