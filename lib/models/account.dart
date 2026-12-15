enum UserRole {
  seeker('Pencari Kerja'),
  employer('Perusahaan');

  const UserRole(this.label);
  final String label;
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role.name,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };

  static AppUser? fromJson(dynamic value) {
    if (value is! Map) return null;
    final role = UserRole.values
        .where((item) => item.name == value['role'])
        .firstOrNull;
    final id = '${value['id'] ?? ''}'.trim();
    final email = '${value['email'] ?? ''}'.trim();
    if (role == null || id.isEmpty || email.isEmpty) return null;
    return AppUser(
      id: id,
      name: '${value['name'] ?? ''}'.trim(),
      email: email,
      role: role,
      createdAt: DateTime.tryParse('${value['createdAt']}') ?? DateTime.now(),
    );
  }
}

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}
