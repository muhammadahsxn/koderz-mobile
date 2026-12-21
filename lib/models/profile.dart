/// The logged-in user, as GET /api/profile/me sends it.
library;

class Profile {
  const Profile({
    required this.fullName,
    required this.email,
    this.avatarUrl,
    this.role = 'student',
    this.createdAt,
  });

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    fullName: json['full_name'] as String? ?? '',
    email: json['email'] as String? ?? '',
    avatarUrl: json['avatar_url'] as String?,
    role: json['role'] as String? ?? 'student',
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
  );

  final String fullName;
  final String email;
  final String? avatarUrl;
  final String role;
  final DateTime? createdAt;

  /// Only for what the app shows. The server checks the role itself.
  bool get isAdmin => role == 'admin';

  String get displayName => fullName.isNotEmpty ? fullName : email;

  String get firstName => displayName.split(' ').first;

  /// Shown when there is no profile picture.
  String get initial =>
      displayName.isEmpty ? '?' : displayName[0].toUpperCase();
}
