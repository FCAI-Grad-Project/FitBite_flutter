// lib/features/profile/models/profile_models.dart

class UserProfile2{
  final String id;
  final String email;
  final ProfileData2 profile;

  UserProfile2({
    required this.id,
    required this.email,
    required this.profile,
  });

  factory UserProfile2.fromJson(Map<String, dynamic> json) {
    return UserProfile2(
      id: json['id'],
      email: json['email'],
      profile: ProfileData2.fromJson(json['profile']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'profile': profile.toJson(),
    };
  }
}

class ProfileData2 {
  final String? name;
  final String? imageUrl;
  final String? gender;
  final String? dateOfBirth;
  final int? age;
  final double? height;
  final double? weight;
  final double? waistCm;
  final String? activityLevel;
  final String? progressPace;
  final String? cookingSkill;
  final String? bodyType;
  final String? timeZone;

  ProfileData2({
    this.name,
    this.imageUrl,
    this.gender,
    this.dateOfBirth,
    this.age,
    this.height,
    this.weight,
    this.waistCm,
    this.activityLevel,
    this.progressPace,
    this.cookingSkill,
    this.bodyType,
    this.timeZone,
  });

  factory ProfileData2.fromJson(Map<String, dynamic> json) {
    return ProfileData2(
      name: json['name'],
      imageUrl: json['image_url'] as String?,
      gender: json['gender'],
      dateOfBirth: json['date_of_birth'],
      age: json['age'],
      height: (json['height'] as num?)?.toDouble(),
      weight: (json['weight'] as num?)?.toDouble(),
      waistCm: (json['waist_cm'] as num?)?.toDouble(),
      activityLevel: json['activity_level'],
      progressPace: json['progress_pace'],
      cookingSkill: json['cooking_skill'],
      bodyType: json['body_type'],
      timeZone: json['time_zone'],
    );
  }

  // Omits null fields entirely (rather than sending them as explicit JSON
  // `null`) so editing e.g. just the username doesn't wipe out body_type/
  // waist_cm/cooking_skill server-side — the backend treats a present-but-
  // null value as "clear this field" for several of these columns, but an
  // absent key as "leave it untouched". body_type in particular has no
  // edit UI at all, so without this it would be nulled out on every save.
  Map<String, dynamic> toJson() {
    return {
      if (name != null) 'name': name,
      if (gender != null) 'gender': gender,
      if (dateOfBirth != null) 'date_of_birth': dateOfBirth,
      if (height != null) 'height': height,
      if (weight != null) 'weight': weight,
      if (waistCm != null) 'waist_cm': waistCm,
      if (activityLevel != null) 'activity_level': activityLevel,
      if (progressPace != null) 'progress_pace': progressPace,
      if (cookingSkill != null) 'cooking_skill': cookingSkill,
      if (bodyType != null) 'body_type': bodyType,
      if (timeZone != null) 'time_zone': timeZone,
    };
  }

  ProfileData2 copyWith({
    String? name,
    String? imageUrl,
    String? gender,
    String? dateOfBirth,
    int? age,
    double? height,
    double? weight,
    double? waistCm,
    String? activityLevel,
    String? progressPace,
    String? cookingSkill,
    String? bodyType,
    String? timeZone,
  }) {
    return ProfileData2(
      name: name ?? this.name,
      imageUrl: imageUrl ?? this.imageUrl,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      age: age ?? this.age,
      height: height ?? this.height,
      weight: weight ?? this.weight,
      waistCm: waistCm ?? this.waistCm,
      activityLevel: activityLevel ?? this.activityLevel,
      progressPace: progressPace ?? this.progressPace,
      cookingSkill: cookingSkill ?? this.cookingSkill,
      bodyType: bodyType ?? this.bodyType,
      timeZone: timeZone ?? this.timeZone,
    );
  }
}
// lib/features/profile/models/goal_models.dart

class UserGoals2 {
  final String? goalType;
  final double? targetWeight;
  final double? startWeight;
  final String? dietaryType;
  final double? calories;
  final double? protein;
  final double? fat;
  final double? carbs;

  UserGoals2({
    this.goalType,
    this.targetWeight,
    this.startWeight,
    this.dietaryType,
    this.calories,
    this.protein,
    this.fat,
    this.carbs,
  });

  factory UserGoals2.fromJson(Map<String, dynamic> json) {
    return UserGoals2(
      goalType: json['goal_type'],
      targetWeight: (json['target_weight'] as num?)?.toDouble(),
      startWeight: (json['start_weight'] as num?)?.toDouble(),
      dietaryType: json['dietary_type'],
      calories: (json['calories'] as num?)?.toDouble(),
      protein: (json['protein'] as num?)?.toDouble(),
      fat: (json['fat'] as num?)?.toDouble(),
      carbs: (json['carbs'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (goalType != null) 'goal_type': goalType,
      if (targetWeight != null) 'target_weight': targetWeight,
      if (dietaryType != null) 'dietary_type': dietaryType,
    };
  }
}

class GoalStatus2 {
  final Map<String, dynamic>? data;

  GoalStatus2({this.data});

  factory GoalStatus2.fromJson(Map<String, dynamic> json) {
    return GoalStatus2(
      data: json['data'] as Map<String, dynamic>?,
    );
  }
}
// lib/features/profile/models/allergy_models.dart

class Allergy2 {
  final String id;
  final String name;
  final String? description;

  Allergy2({
    required this.id,
    required this.name,
    this.description,
  });

  factory Allergy2.fromJson(Map<String, dynamic> json) {
    return Allergy2(
      id: json['id'],
      name: json['name'],
      description: json['description'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
    };
  }
}

class UserAllergy2 {
  final Allergy2 allergy;
  final String severity;

  UserAllergy2({
    required this.allergy,
    required this.severity,
  });

  factory UserAllergy2.fromJson(Map<String, dynamic> json) {
    return UserAllergy2(
      allergy: Allergy2.fromJson(json['allergy']),
      severity: json['severity'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'allergy': allergy.toJson(),
      'severity': severity,
    };
  }
}

class AllergiesResponse {
  final List<UserAllergy2> allergies;

  AllergiesResponse({required this.allergies});

  factory AllergiesResponse.fromJson(Map<String, dynamic> json) {
    final list = json['data']['allergies'] as List;
    return AllergiesResponse(
      allergies: list.map((e) => UserAllergy2.fromJson(e)).toList(),
    );
  }
}
