import 'package:flutter/material.dart';
import '../models/profile_model.dart';
import '../services/profile_service.dart';
import '../themes/profile_theme.dart';
import '../widgets/profile_widgets.dart';

class UserProfilePage extends StatefulWidget {
  const UserProfilePage({super.key});

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  bool _isDark = false;
  ProfileColors get c => _isDark ? ProfileColors.dark : ProfileColors.light;

  bool _isEditing = false;

  String? _weightError;
  String? _heightError;
  String? _targetWeightError;
  String? _emailError;
  String? _nameError;
  String? _locationError;
  String? _dobError;

  final _profileService = ProfileService();
  bool _profileLoading = false;
  UserProfileData? _profileData;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _locationCtrl = TextEditingController(text: 'Egypt');
  String _gender = 'Male';
  DateTime _dob = DateTime(1994, 7, 15);

  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _targetWeightCtrl = TextEditingController(text: '72');
  String _activityLevel = 'Moderate (3–5×/wk)';

  double get _bmi {
    final w = double.tryParse(_weightCtrl.text) ?? 0;
    final h = double.tryParse(_heightCtrl.text) ?? 0;
    if (h == 0) return 0;
    return w / ((h / 100) * (h / 100));
  }

  String _mainGoal = 'Lose weight';
  String _intensity = 'Balanced';
  String _cookingSkill = 'Beginner';
  String _dietType = 'Mediterranean';

  final List<SelectableChip> _allergies = [
    SelectableChip('Gluten (Celiac)', state: ChipState.active),
    SelectableChip('Dairy', state: ChipState.active),
    SelectableChip('Tree nuts', state: ChipState.active),
    SelectableChip('Lactose intolerance'),
    SelectableChip('Peanut'),
    SelectableChip('Eggs'),
    SelectableChip('Milk'),
    SelectableChip('Seafood'),
    SelectableChip('Soy'),
  ];

  final List<SelectableChip> _conditions = [
    SelectableChip('Insulin resistance', state: ChipState.active),
    SelectableChip('Diabetes mellitus'),
    SelectableChip('Cardiovascular disease'),
    SelectableChip('Hypertension'),
    SelectableChip('Obesity'),
    SelectableChip('Chronic kidney disease'),
    SelectableChip('IBS'),
    SelectableChip('GERD'),
    SelectableChip('Anemia'),
  ];

  final List<FoodItem> _foods = [
    FoodItem('Grilled chicken', liked: true),
    FoodItem('Avocado', liked: true),
    FoodItem('Olive oil', liked: true),
    FoodItem('Mushrooms', liked: false),
  ];
  final _foodInputCtrl = TextEditingController();
  bool _addFoodLiked = true;

  final List<MealReminder> _reminders = [
    MealReminder('Breakfast reminder', 'Get notified before breakfast', enabled: true),
    MealReminder('Lunch reminder', 'Get notified before lunch', enabled: false),
    MealReminder('Dinner reminder', 'Get notified before dinner', enabled: true),
  ];

  bool _allergiesOpen = true;
  bool _conditionsOpen = true;
  bool _foodPrefsOpen = true;
  bool _remindersOpen = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _profileLoading = true);
    try {
      final data = await _profileService.getMe();
      if (!mounted) return;
      setState(() {
        _profileData     = data;
        _nameCtrl.text   = data.name;
        _emailCtrl.text  = data.email;
        _weightCtrl.text = data.weight.toInt().toString();
        _heightCtrl.text = data.height.toInt().toString();
        _gender          = _mapGender(data.gender);
        _activityLevel   = _mapActivity(data.activityLevel);
        _cookingSkill    = _mapCooking(data.cookingSkill);
        _intensity       = _mapPace(data.progressPace);
      });
    } catch (e) {
      debugPrint('Failed to load profile: $e');
    } finally {
      if (mounted) setState(() => _profileLoading = false);
    }
  }

  Future<void> _saveProfile() async {
    if (!_validateFields()) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Please fill all required fields correctly'),
        backgroundColor: c.redBg,
      ));
      return;
    }
    setState(() => _profileLoading = true);
    try {
      final updated = (_profileData ?? UserProfileData(
        id: '', email: _emailCtrl.text.trim(),
        name: '', gender: '', age: 0, height: 0, weight: 0,
        activityLevel: '', progressPace: '', cookingSkill: '', timeZone: 'UTC',
      )).copyWith(
        name:          _nameCtrl.text.trim(),
        gender:        _gender.toUpperCase(),
        height:        double.tryParse(_heightCtrl.text) ?? 0,
        weight:        double.tryParse(_weightCtrl.text) ?? 0,
        activityLevel: _unmapActivity(_activityLevel),
        progressPace:  _unmapPace(_intensity),
        cookingSkill:  _unmapCooking(_cookingSkill),
      );
      final saved = await _profileService.updateMe(updated);
      if (!mounted) return;
      setState(() { _profileData = saved; _isEditing = false; });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('Profile saved!'), backgroundColor: c.accent),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _profileLoading = false);
    }
  }

  // ── Field mappers ────────────────────────────────────────────────
  String _mapGender(String g) => switch (g.toUpperCase()) {
    'FEMALE' => 'Female', 'OTHER' => 'Other', _ => 'Male',
  };
  String _mapActivity(String a) => switch (a.toUpperCase()) {
    'LIGHTLY_ACTIVE'     => 'Light (1–2×/wk)',
    'MODERATELY_ACTIVE'  => 'Moderate (3–5×/wk)',
    'VERY_ACTIVE'        => 'Active (6–7×/wk)',
    'EXTRA_ACTIVE'       => 'Very active',
    _                    => 'Sedentary',
  };
  String _unmapActivity(String a) => switch (a) {
    'Light (1–2×/wk)'    => 'LIGHTLY_ACTIVE',
    'Moderate (3–5×/wk)' => 'MODERATELY_ACTIVE',
    'Active (6–7×/wk)'   => 'VERY_ACTIVE',
    'Very active'        => 'EXTRA_ACTIVE',
    _                    => 'SEDENTARY',
  };
  String _mapCooking(String s) => switch (s.toUpperCase()) {
    'INTERMEDIATE' => 'Intermediate', 'ADVANCED' => 'Advanced', _ => 'Beginner',
  };
  String _unmapCooking(String s) => switch (s) {
    'Intermediate' => 'INTERMEDIATE', 'Advanced' => 'ADVANCED', _ => 'BEGINNER',
  };
  String _mapPace(String p) => switch (p.toUpperCase()) {
    'RELAXED'    => 'Relaxed', 'AGGRESSIVE' => 'Aggressive', _ => 'Balanced',
  };
  String _unmapPace(String p) => switch (p) {
    'Relaxed' => 'RELAXED', 'Aggressive' => 'AGGRESSIVE', _ => 'BALANCED',
  };

  ({String label, Color bg, Color fg}) _bmiInfo() {
    final b = _bmi;
    if (b < 18.5) return (label: 'Underweight', bg: c.blueBg, fg: c.blueText);
    if (b < 25) return (label: 'Normal', bg: c.greenBg, fg: c.greenText);
    if (b < 30) return (label: 'Overweight', bg: c.amberBg, fg: c.amberText);
    return (label: 'Obese', bg: c.redBg, fg: c.redText);
  }

  void _addFood() {
    final v = _foodInputCtrl.text.trim();
    if (v.isEmpty) return;
    setState(() {
      _foods.add(FoodItem(v, liked: _addFoodLiked));
      _foodInputCtrl.clear();
    });
  }

  void _validateName(String value) {
    setState(() {
      _nameError = value.trim().isEmpty ? 'Required' : null;
    });
  }

  void _validateEmailRealTime(String value) {
    setState(() {
      _emailError = _validateEmail(value);
    });
  }

  String? _validateEmail(String email) {
    if (email.isEmpty) return 'Required';
    final emailRegex = RegExp(r'^[\w.-]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(email)) return 'Invalid email';
    return null;
  }

  void _validateLocation(String value) {
    setState(() {
      _locationError = value.trim().isEmpty ? 'Required' : null;
    });
  }

  void _validateWeightRealTime(String value) {
    setState(() {
      _weightError = _validateWeight(value);
    });
  }

  String? _validateWeight(String weight) {
    if (weight.isEmpty) return 'Required';
    final w = double.tryParse(weight);
    if (w == null) return 'Invalid number';
    if (w < 20) return 'Too low';
    if (w > 300) return 'Too high';
    return null;
  }

  void _validateHeightRealTime(String value) {
    setState(() {
      _heightError = _validateHeight(value);
    });
  }

  String? _validateHeight(String height) {
    if (height.isEmpty) return 'Required';
    final h = double.tryParse(height);
    if (h == null) return 'Invalid number';
    if (h < 50) return 'Too low';
    if (h > 300) return 'Too high';
    return null;
  }

  void _validateTargetWeightRealTime(String value) {
    setState(() {
      _targetWeightError = value.trim().isEmpty ? 'Required' : null;
    });
  }

  void _validateDob(DateTime date) {
    setState(() {
      if (date.isAfter(DateTime.now())) {
        _dobError = 'Date cannot be in future';
      } else {
        _dobError = null;
      }
    });
  }

  bool _validateFields() {
    bool isValid = true;

    _validateName(_nameCtrl.text);
    _validateEmailRealTime(_emailCtrl.text);
    _validateLocation(_locationCtrl.text);
    _validateDob(_dob);
    _validateWeightRealTime(_weightCtrl.text);
    _validateHeightRealTime(_heightCtrl.text);
    _validateTargetWeightRealTime(_targetWeightCtrl.text);

    if (_nameError != null || _emailError != null || _locationError != null ||
        _dobError != null || _weightError != null || _heightError != null ||
        _targetWeightError != null) {
      isValid = false;
    }
    return isValid;
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(
        fontFamily: 'SF Pro Text',
        scaffoldBackgroundColor: c.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: c.accent,
          brightness: _isDark ? Brightness.dark : Brightness.light,
        ),
      ),
      child: Scaffold(
        backgroundColor: c.bg,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildTopBar(),
                  const SizedBox(height: 14),
                  _buildProfileCard(),
                  const SizedBox(height: 14),
                  _buildPersonalCard(),
                  const SizedBox(height: 14),
                  _buildBodyStatsCard(),
                  const SizedBox(height: 14),
                  _buildGoalsDietCard(),
                  const SizedBox(height: 14),
                  _buildCollapsibleChipCard(
                    icon: '⚠',
                    iconBg: c.redBg,
                    title: 'Allergies',
                    chips: _allergies,
                    activeColor: ChipState.active,
                    isOpen: _allergiesOpen,
                    onToggle: () => setState(() => _allergiesOpen = !_allergiesOpen),
                    activeBg: c.redBg,
                    activeFg: c.redText,
                    activeBorder: c.redBorder,
                  ),
                  const SizedBox(height: 14),
                  _buildCollapsibleChipCard(
                    icon: '🏥',
                    iconBg: c.purpleBg,
                    title: 'Health conditions',
                    chips: _conditions,
                    activeColor: ChipState.active,
                    isOpen: _conditionsOpen,
                    onToggle: () => setState(() => _conditionsOpen = !_conditionsOpen),
                    activeBg: c.greenBg,
                    activeFg: c.greenText,
                    activeBorder: c.greenBorder,
                  ),
                  const SizedBox(height: 14),
                  _buildFoodPrefsCard(),
                  const SizedBox(height: 14),
                  _buildRemindersCard(),
                  const SizedBox(height: 14),
                  _buildSaveButton(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: c.bgSurface, shape: BoxShape.circle),
            child: Icon(Icons.chevron_left, size: 22, color: c.textPrimary),
          ),
        ),
        const SizedBox(width: 8),
        ThemePill(isDark: _isDark, onToggle: () => setState(() => _isDark = !_isDark)),
        Expanded(
          child: Center(
            child: Text('My profile',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: c.textPrimary)),
          ),
        ),
        if (!_isEditing)
          GestureDetector(
            onTap: () => setState(() => _isEditing = true),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
              decoration: BoxDecoration(
                color: c.greenBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: c.greenBorder, width: 0.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.edit, size: 11, color: c.greenText),
                  const SizedBox(width: 5),
                  Text('Edit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: c.greenText)),
                ],
              ),
            ),
          )
        else
          const SizedBox(width: 74),
      ],
    );
  }

  Widget _buildProfileCard() {
    return ProfileCard(
      c: c,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProfileAvatar(initials: 'AK', color: c.accent),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_nameCtrl.text, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: c.textPrimary)),
                            const SizedBox(height: 3),
                            Text(_emailCtrl.text, style: TextStyle(fontSize: 13, color: c.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: [_mainGoal, _dietType, _activityLevel.split(' ')[0]]
                        .map((t) => ProfileTagChip(label: t, c: c))
                        .toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalCard() {
    return ProfileCard(
      c: c,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(icon: '👤', iconBg: c.greenBg, title: 'Personal', c: c),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
            child: Column(
              children: [
                Row(children: [
                  Expanded(child: ProfileInputField(
                    label: 'Full name',
                    controller: _nameCtrl,
                    c: c,
                    readOnly: !_isEditing,
                    errorText: _nameError,
                    onChanged: _isEditing ? _validateName : null,
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: ProfileInputField(
                    label: 'Email',
                    controller: _emailCtrl,
                    c: c,
                    readOnly: !_isEditing,
                    errorText: _emailError,
                    onChanged: _isEditing ? _validateEmailRealTime : null,
                  )),
                ]),
                const SizedBox(height: 11),
                Row(children: [
                  Expanded(child: ProfileDropdownField<String>(
                    label: 'Gender',
                    value: _gender,
                    items: const ['Male', 'Female', 'Other'],
                    onChanged: _isEditing ? (v) => setState(() => _gender = v!) : null,
                    c: c,
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: ProfileDateField(
                    label: 'Date of birth',
                    value: _dob,
                    c: c,
                    readOnly: !_isEditing,
                    errorText: _dobError,
                    onChanged: (d) {
                      setState(() => _dob = d);
                      _validateDob(d);
                    },
                  )),
                ]),
                const SizedBox(height: 11),
                ProfileInputField(
                  label: 'Location',
                  controller: _locationCtrl,
                  c: c,
                  readOnly: !_isEditing,
                  errorText: _locationError,
                  suffixIcon: _isEditing ? Icons.map : null,
                  onChanged: _isEditing ? _validateLocation : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyStatsCard() {
    final bmi = _bmiInfo();
    return ProfileCard(
      c: c,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(icon: '📏', iconBg: c.amberBg, title: 'Body stats', c: c),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('BMI', style: TextStyle(fontSize: 12, color: c.textSecondary)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(_bmi.toStringAsFixed(1),
                        style: TextStyle(fontSize: 32, fontWeight: FontWeight.w600, color: c.textPrimary)),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(color: bmi.bg, borderRadius: BorderRadius.circular(24)),
                      child: Text(bmi.label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: bmi.fg)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          ProfileDivider(c: c),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              children: [
                ProfileInputField(
                  label: 'Current weight (kg)',
                  controller: _weightCtrl,
                  keyboardType: TextInputType.number,
                  c: c,
                  readOnly: !_isEditing,
                  errorText: _weightError,
                  onChanged: _isEditing ? (v) {
                    _validateWeightRealTime(v);
                    setState(() {});
                  } : null,
                ),
                const SizedBox(height: 14),
                ProfileInputField(
                  label: 'Height (cm)',
                  controller: _heightCtrl,
                  keyboardType: TextInputType.number,
                  c: c,
                  readOnly: !_isEditing,
                  errorText: _heightError,
                  onChanged: _isEditing ? (v) {
                    _validateHeightRealTime(v);
                    setState(() {});
                  } : null,
                ),
                const SizedBox(height: 14),
                ProfileInputField(
                  label: 'Target weight (kg)',
                  controller: _targetWeightCtrl,
                  keyboardType: TextInputType.number,
                  c: c,
                  readOnly: !_isEditing,
                  errorText: _targetWeightError,
                  onChanged: _isEditing ? _validateTargetWeightRealTime : null,
                ),
                const SizedBox(height: 14),
                ProfileDropdownField<String>(
                  label: 'Activity level',
                  value: _activityLevel,
                  items: const ['Sedentary', 'Light (1–2×/wk)', 'Moderate (3–5×/wk)', 'Active (6–7×/wk)', 'Very active'],
                  onChanged: _isEditing ? (v) => setState(() => _activityLevel = v!) : null,
                  c: c,
                ),
              ],
            ),
          ),
          ProfileDivider(c: c),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 13, 16, 7),
            child: Text('Body fat photo',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500,
                    color: c.textSecondary, letterSpacing: 0.7)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: PhotoUpload(c: c),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalsDietCard() {
    return ProfileCard(
      c: c,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(icon: '🎯', iconBg: c.blueBg, title: 'Goals & diet', c: c),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
            child: Column(
              children: [
                ProfileDropdownField<String>(
                  label: 'Main goal',
                  value: _mainGoal,
                  items: const ['Lose weight', 'Maintain weight', 'Gain muscle', 'Improve fitness', 'Manage health condition'],
                  onChanged: _isEditing ? (v) => setState(() => _mainGoal = v!) : null,
                  c: c,
                ),
                const SizedBox(height: 11),
                ProfileDropdownField<String>(
                  label: 'Intensity',
                  value: _intensity,
                  items: const ['Relaxed', 'Balanced', 'Aggressive'],
                  onChanged: _isEditing ? (v) => setState(() => _intensity = v!) : null,
                  c: c,
                ),
                const SizedBox(height: 11),
                ProfileDropdownField<String>(
                  label: 'Cooking skill',
                  value: _cookingSkill,
                  items: const ['Beginner', 'Intermediate', 'Advanced'],
                  onChanged: _isEditing ? (v) => setState(() => _cookingSkill = v!) : null,
                  c: c,
                ),
                const SizedBox(height: 11),
                ProfileDropdownField<String>(
                  label: 'Diet type',
                  value: _dietType,
                  items: const ['Classic', 'Low calories', 'High protein', 'Keto', 'Intermittent fasting',
                    'Mediterranean', 'DASH diet', 'Paleo', 'Vegetarian', 'Vegan', 'Pescatarian', 'Diabetic-friendly'],
                  onChanged: _isEditing ? (v) => setState(() => _dietType = v!) : null,
                  c: c,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollapsibleChipCard({
    required String icon,
    required Color iconBg,
    required String title,
    required List<SelectableChip> chips,
    required ChipState activeColor,
    required bool isOpen,
    required VoidCallback onToggle,
    required Color activeBg,
    required Color activeFg,
    required Color activeBorder,
  }) {
    return ProfileCard(
      c: c,
      child: Column(
        children: [
          CollapsibleHeader(
            icon: icon, iconBg: iconBg, title: title,
            isOpen: isOpen, onToggle: onToggle, c: c,
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Column(
              children: [
                ProfileDivider(c: c),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: chips.map((chip) {
                      final isActive = chip.state == ChipState.active;
                      return GestureDetector(
                        onTap: _isEditing ? () => setState(() {
                          chip.state = isActive ? ChipState.inactive : ChipState.active;
                        }) : null,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: isActive ? activeBg : c.bgSurface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isActive ? activeBorder : c.border,
                              width: 0.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(chip.label,
                                  style: TextStyle(fontSize: 13, color: isActive ? activeFg : c.textSecondary)),
                              if (isActive && _isEditing) ...[
                                const SizedBox(width: 4),
                                Text('✕', style: TextStyle(fontSize: 10, color: isActive ? activeFg : c.textHint,
                                    fontWeight: FontWeight.w400)),
                              ],
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
            crossFadeState: isOpen ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 280),
          ),
        ],
      ),
    );
  }

  Widget _buildFoodPrefsCard() {
    final liked = _foods.where((f) => f.liked).toList();
    final disliked = _foods.where((f) => !f.liked).toList();

    return ProfileCard(
      c: c,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CollapsibleHeader(
            icon: '🥗', iconBg: c.greenBg, title: 'Food preferences',
            isOpen: _foodPrefsOpen,
            onToggle: () => setState(() => _foodPrefsOpen = !_foodPrefsOpen),
            c: c,
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProfileDivider(c: c),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Liked', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: c.textSecondary)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: liked.map((f) => FoodChip(
                          item: f, c: c,
                          enabled: _isEditing,
                          onToggle: () => setState(() => f.liked = !f.liked),
                          onRemove: () => setState(() => _foods.remove(f)),
                        )).toList(),
                      ),
                      const SizedBox(height: 14),
                      Text('Disliked', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: c.textSecondary)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: disliked.map((f) => FoodChip(
                          item: f, c: c,
                          enabled: _isEditing,
                          onToggle: () => setState(() => f.liked = !f.liked),
                          onRemove: () => setState(() => _foods.remove(f)),
                        )).toList(),
                      ),
                      if (_isEditing) ...[
                        const SizedBox(height: 14),
                        Row(children: [
                          Expanded(
                            child: RawInputBox(controller: _foodInputCtrl, hint: 'Add a food...', c: c),
                          ),
                          const SizedBox(width: 7),
                          DropdownBox<bool>(
                            value: _addFoodLiked,
                            items: const [true, false],
                            labels: const ['👍 Like', '👎 Dislike'],
                            onChanged: (v) => setState(() => _addFoodLiked = v!),
                            c: c,
                          ),
                          const SizedBox(width: 7),
                          SmallButton(label: 'Add', c: c, onPressed: _addFood),
                        ]),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            crossFadeState: _foodPrefsOpen ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 280),
          ),
        ],
      ),
    );
  }

  Widget _buildRemindersCard() {
    return ProfileCard(
      c: c,
      child: Column(
        children: [
          CollapsibleHeader(
            icon: '🔔', iconBg: c.blueBg, title: 'Meal reminders',
            isOpen: _remindersOpen,
            onToggle: () => setState(() => _remindersOpen = !_remindersOpen),
            c: c,
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Column(
              children: [
                ProfileDivider(c: c),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                  child: Column(
                    children: _reminders.asMap().entries.map((e) {
                      final i = e.key;
                      final r = e.value;
                      return Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(r.title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: c.textPrimary)),
                                    const SizedBox(height: 2),
                                    Text(r.subtitle, style: TextStyle(fontSize: 12, color: c.textSecondary)),
                                  ],
                                ),
                              ),
                              Switch(
                                value: r.enabled,
                                onChanged: _isEditing ? (v) => setState(() => r.enabled = v) : null,
                                activeThumbColor: c.accent,
                                activeTrackColor: c.accent.withValues(alpha: 0.3),
                                inactiveThumbColor: Colors.white,
                                inactiveTrackColor: c.bgTinted,
                              ),
                            ],
                          ),
                          if (i < _reminders.length - 1) ...[
                            const SizedBox(height: 4),
                            ProfileDivider(c: c),
                            const SizedBox(height: 4),
                          ],
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
            crossFadeState: _remindersOpen ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 280),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: (_isEditing && !_profileLoading) ? _saveProfile : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 0,
          disabledBackgroundColor: c.bgTinted,
        ),
        child: _profileLoading && _isEditing
            ? const SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : Text(
                _isEditing ? 'Save profile' : 'Profile saved',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
              ),
      ),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _locationCtrl.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    _targetWeightCtrl.dispose();
    _foodInputCtrl.dispose();
    super.dispose();
  }
}
