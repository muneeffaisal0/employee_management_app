enum UserRole {
  admin,
  seniorManager,
  manager,
  employee,
}

extension UserRoleExtension on UserRole {
  String get displayName {
    switch (this) {
      case UserRole.admin:
        return 'Admin';
      case UserRole.seniorManager:
        return 'Senior Manager';
      case UserRole.manager:
        return 'Manager';
      case UserRole.employee:
        return 'Employee';
    }
  }

  int get level {
    switch (this) {
      case UserRole.admin:
        return 4;
      case UserRole.seniorManager:
        return 3;
      case UserRole.manager:
        return 2;
      case UserRole.employee:
        return 1;
    }
  }
}

class User {
  final String id;
  final String email;
  final String name;
  final UserRole role;
  final String? managerId;
  final String? managerName;
  final DateTime createdAt;
  final DateTime? lastLoginAt;
  final bool isActive;

  const User({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.managerId,
    this.managerName,
    required this.createdAt,
    this.lastLoginAt,
    this.isActive = true,
  });

  User copyWith({
    String? id,
    String? email,
    String? name,
    UserRole? role,
    String? managerId,
    String? managerName,
    DateTime? createdAt,
    DateTime? lastLoginAt,
    bool? isActive,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      managerId: managerId ?? this.managerId,
      managerName: managerName ?? this.managerName,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'role': role.name,
      'managerId': managerId,
      'managerName': managerName,
      'createdAt': createdAt.toIso8601String(),
      'lastLoginAt': lastLoginAt?.toIso8601String(),
      'isActive': isActive,
    };
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      email: json['email'] as String,
      name: json['name'] as String,
      role: UserRole.values.firstWhere(
        (e) => e.name == json['role'],
        orElse: () => UserRole.employee,
      ),
      managerId: json['managerId'] as String?,
      managerName: json['managerName'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastLoginAt: json['lastLoginAt'] != null
          ? DateTime.parse(json['lastLoginAt'] as String)
          : null,
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  bool canManage(User otherUser) {
    if (role == UserRole.admin) return true;
    if (role.level <= otherUser.role.level) return false;
    return true;
  }

  @override
  String toString() {
    return 'User(id: $id, name: $name, role: ${role.displayName})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is User && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}