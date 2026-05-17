class UserModel {
  final String id;
  final String email;
  final String? roleId;
  final String? name;
  final String? profileImage;

  UserModel({
    required this.id,
    required this.email,
    this.roleId,
    this.name,
    this.profileImage,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? json['_id'] ?? '',
      email: json['email'] ?? '',
      roleId: json['role_id'],
      name: json['name'],
      profileImage: json['profile_image'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'role_id': roleId,
      'name': name,
      'profile_image': profileImage,
    };
  }
}

class AuthResponse {
  final bool success;
  final String? accessToken;
  final String? refreshToken;
  final UserModel? user;
  final String? message;

  AuthResponse({
    required this.success,
    this.accessToken,
    this.refreshToken,
    this.user,
    this.message,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    return AuthResponse(
      success: json['success'] ?? false,
      accessToken: data != null ? data['access_token'] : null,
      refreshToken: data != null ? data['refresh_token'] : null,
      user: (data != null && data['user'] != null) 
          ? UserModel.fromJson(data['user']) 
          : null,
      message: json['message'],
    );
  }
}
