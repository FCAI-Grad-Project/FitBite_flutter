// lib/features/setup/models/profile_models.dart

enum Gender { MALE, FEMALE, OTHER }
enum ActivityLevel { SEDENTARY, LIGHTLY_ACTIVE, MODERATELY_ACTIVE, VERY_ACTIVE, EXTRA_ACTIVE }

// 👈 تم تعديل المسميات هنا بالظبط لتطابق الـ Schema بتاعة الباك إند
enum ProgressPace { RELAXED, BALANCED, AGGRESSIVE }

enum CookingSkill { BEGINNER, INTERMEDIATE, ADVANCED }
enum BodyType { ECTOMORPH, MESOMORPH, ENDOMORPH }
enum GoalType { LOSE_WEIGHT, MAINTAIN, GAIN_MUSCLE }
enum DietaryType { MEDITERRANEAN, BALANCED, VEGAN, PESCATARIAN, KETO }

class ProfileSetupDto {
  final String name;
  final Gender gender;
  final String dateOfBirth;
  final double height;
  final double weight;
  final double? waistCm;
  final ActivityLevel activityLevel;
  final ProgressPace progressPace;
  final CookingSkill cookingSkill;
  final BodyType? bodyType;
  final String timeZone;
  final GoalType goalType;
  final DietaryType dietaryType;
  final double? targetWeight;


  const ProfileSetupDto({
    required this.name,
    required this.gender,
    required this.dateOfBirth,
    required this.height,
    required this.weight,
    this.waistCm,
    required this.activityLevel,
    required this.progressPace,
    required this.cookingSkill,
    this.bodyType,
    required this.timeZone,
    required this.goalType,
    required this.dietaryType,
    this.targetWeight,

  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'gender': gender.name,
    'date_of_birth': dateOfBirth,
    'height': height,
    'weight': weight,
    if (waistCm != null) 'waist_cm': waistCm,
    'activity_level': activityLevel.name,
    'progress_pace': progressPace.name, // 👈 هتبعت الاسم الجديد كابيتال تلقائياً
    'cooking_skill': cookingSkill.name,
    if (bodyType != null) 'body_type': bodyType!.name,
    'time_zone': timeZone,
    'goal_type': goalType.name,
    'dietary_type': dietaryType.name,
    if (targetWeight != null) 'target_weight': targetWeight,
  };
}

class ProfileSetupResult {
  final String userId;
  final String name;
  final String email;
  final bool profileCompleted;

  const ProfileSetupResult({
    required this.userId,
    required this.name,
    required this.email,
    required this.profileCompleted,
  });

  factory ProfileSetupResult.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final profile = data?['profile'];
    return ProfileSetupResult(
      userId: profile?['user_id'] ?? data?['user_id'] ?? '',
      name: profile?['name'] ?? '',
      email: data?['email'] ?? '',
      profileCompleted: true,
    );
  }
}

class AllergyModel {
  final String id;
  final String name;
  final String description;

  const AllergyModel({
    required this.id,
    required this.name,
    required this.description,
  });

  factory AllergyModel.fromJson(Map<String, dynamic> json) => AllergyModel(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String? ?? '',
  );
}

class UserAllergyModel {
  final AllergyModel allergy;
  final String severity;

  const UserAllergyModel({required this.allergy, required this.severity});

  factory UserAllergyModel.fromJson(Map<String, dynamic> json) => UserAllergyModel(
    allergy: AllergyModel.fromJson(json['allergy'] as Map<String, dynamic>),
    severity: json['severity'] as String,
  );
}
class UserProfileData {
  final String name;
  final String? imageUrl;
  final double weight;
  final double height;
  final double waistCm;

  const UserProfileData({
    required this.name,
    this.imageUrl,
    required this.weight,
    required this.height,
    required this.waistCm,
  });

  factory UserProfileData.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? json;
    final profile = data['profile'] ?? data;
    return UserProfileData(
      name: (data['name'] ?? profile['name'] ?? '').toString(),
      imageUrl: data['image_url'] as String? ?? profile['image_url'] as String?,
      weight: (profile['weight'] ?? 0).toDouble(),
      height: (profile['height'] ?? 0).toDouble(),
      waistCm: (profile['waist_cm'] ?? 0).toDouble(),
    );
  }
}