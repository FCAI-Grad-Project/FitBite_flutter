enum ChipState { inactive, active, excluded }

class SelectableChip {
  final String label;
  ChipState state;
  SelectableChip(this.label, {this.state = ChipState.inactive});
}

class FoodItem {
  final String label;
  bool liked;
  FoodItem(this.label, {required this.liked});
}

class MealReminder {
  final String title;
  final String subtitle;
  bool enabled;
  MealReminder(this.title, this.subtitle, {required this.enabled});
}

// ── API models ────────────────────────────────────────────────────

class UserProfileData {
  final String id;
  final String email;
  final String name;
  final String? imageUrl;
  final String gender;
  final int age;
  final double height;
  final double weight;
  final double waistCm;
  final String activityLevel;
  final String progressPace;
  final String cookingSkill;
  final String timeZone;

  const UserProfileData({
    required this.id,
    required this.email,
    required this.name,
    this.imageUrl,
    required this.gender,
    required this.age,
    required this.height,
    required this.weight,
    this.waistCm = 0,
    required this.activityLevel,
    required this.progressPace,
    required this.cookingSkill,
    required this.timeZone,
  });

  factory UserProfileData.fromJson(Map<String, dynamic> json) {
    final profile = json['profile'] as Map<String, dynamic>? ?? {};
    return UserProfileData(
      id:            json['id']?.toString() ?? '',
      email:         json['email']?.toString() ?? '',
      name:          profile['name']?.toString() ?? '',
      imageUrl:      profile['image_url']?.toString(),
      gender:        profile['gender']?.toString() ?? '',
      age:           int.tryParse(profile['age']?.toString() ?? '') ?? 0,
      height:        double.tryParse(profile['height']?.toString() ?? '') ?? 0.0,
      weight:        double.tryParse(profile['weight']?.toString() ?? '') ?? 0.0,
      waistCm:       double.tryParse(profile['waist_cm']?.toString() ?? '') ?? 0.0,
      activityLevel: profile['activity_level']?.toString() ?? '',
      progressPace:  profile['progress_pace']?.toString() ?? '',
      cookingSkill:  profile['cooking_skill']?.toString() ?? '',
      timeZone:      profile['time_zone']?.toString() ?? 'UTC',
    );
  }

  Map<String, dynamic> toUpdateJson() => {
    'name':           name,
    'gender':         gender,
    'age':            age,
    'height':         height,
    'weight':         weight,
    'waist_cm':       waistCm,
    'activity_level': activityLevel,
    'progress_pace':  progressPace,
    'cooking_skill':  cookingSkill,
    'time_zone':      timeZone,
  };

  UserProfileData copyWith({
    String? name,
    String? imageUrl,
    String? gender,
    int? age,
    double? height,
    double? weight,
    double? waistCm,
    String? activityLevel,
    String? progressPace,
    String? cookingSkill,
    String? timeZone,
  }) => UserProfileData(
    id:            id,
    email:         email,
    name:          name          ?? this.name,
    imageUrl:      imageUrl      ?? this.imageUrl,
    gender:        gender        ?? this.gender,
    age:           age           ?? this.age,
    height:        height        ?? this.height,
    weight:        weight        ?? this.weight,
    waistCm:       waistCm       ?? this.waistCm,
    activityLevel: activityLevel ?? this.activityLevel,
    progressPace:  progressPace  ?? this.progressPace,
    cookingSkill:  cookingSkill  ?? this.cookingSkill,
    timeZone:      timeZone      ?? this.timeZone,
  );
}
