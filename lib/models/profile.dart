enum UserRole { student, instructor, admin }

class Profile {
  final String id;
  final String universityId;
  final String name;
  final String email;
  final UserRole role;
  final DateTime? createdAt;

  Profile({
    required this.id,
    required this.universityId,
    required this.name,
    required this.email,
    required this.role,
    this.createdAt,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'],
      universityId: json['universityId'],
      name: json['name'],
      email: json['email'],
      role: UserRole.values.firstWhere(
        (role) => role.name == json['role'],
        orElse: () => UserRole.student,
      ),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'universityId': universityId,
      'name': name,
      'email': email,
      'role': role.name,
    };
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'universityId': universityId,
      'name': name,
      'email': email,
      'role': role.name,
    };
  }

  Profile copyWith({
    String? id,
    String? universityId,
    String? name,
    String? email,
    UserRole? role,
    DateTime? createdAt,
  }) {
    return Profile(
      id: id ?? this.id,
      universityId: universityId ?? this.universityId,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

extension UserRoleExtension on UserRole {
  String get displayName {
    switch (this) {
      case UserRole.student:
        return 'Student';
      case UserRole.instructor:
        return 'Instructor';
      case UserRole.admin:
        return 'Admin';
    }
  }

  String get icon {
    switch (this) {
      case UserRole.student:
        return '🎓';
      case UserRole.instructor:
        return '👨‍🏫';
      case UserRole.admin:
        return '🛡️';
    }
  }
}