class OnboardingData {
  String? goal;
  double? targetWeight;
  String? pace;

  double? heightCm;
  double? currentWeight;
  int? dobMonth;
  int? dobDay;
  int? dobYear;
  String? biologicalSex;
  String? bodyPhotoPath;

  String? activityLevel;
  String? dietType;
  Set<String> allergies = {};
  Set<String> conditions = {};
  String? cookingSkill;
  String? mealPrepTime;
  String? motivation;
  String? healthConnection;

  OnboardingData();

  bool get hasConditions =>
      conditions.isNotEmpty && !conditions.contains('none');
}

class SelectOption {
  final String value;
  final String emoji;
  final String label;
  final String subtitle;
  final bool centerLayout;

  const SelectOption({
    required this.value,
    required this.emoji,
    required this.label,
    required this.subtitle,
    this.centerLayout = false,
  });
}

class TagOption {
  final String value;
  final String emoji;
  final String label;
  final bool isNone;

  const TagOption({
    required this.value,
    required this.emoji,
    required this.label,
    this.isNone = false,
  });
}

class HealthConnector {
  final String value;
  final String emoji;
  final String name;
  final String subtitle;
  final String bgColor;

  const HealthConnector({
    required this.value,
    required this.emoji,
    required this.name,
    required this.subtitle,
    required this.bgColor,
  });
}
