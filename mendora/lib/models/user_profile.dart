import 'dart:convert';
import 'user_role.dart';

class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
    required this.phone,
    required this.createdAt,
    this.uid,
    this.photoPath,
    this.photoUrl,
    this.bio = '',
    this.location = '',
    this.role = UserRole.user,
  });

  final String? uid;
  final String name;
  final String email;
  final String phone;
  final DateTime createdAt;
  final String? photoPath;
  final String? photoUrl;
  final String bio;
  final String location;
  final UserRole role;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return 'M';
    }
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserProfile copyWith({
    String? uid,
    String? name,
    String? email,
    String? phone,
    DateTime? createdAt,
    String? photoPath,
    String? photoUrl,
    bool clearPhoto = false,
    String? bio,
    String? location,
    UserRole? role,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      createdAt: createdAt ?? this.createdAt,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
      bio: bio ?? this.bio,
      location: location ?? this.location,
      role: role ?? this.role,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (uid != null && uid!.isNotEmpty) 'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'createdAt': createdAt.toIso8601String(),
      if (photoPath != null && photoPath!.isNotEmpty) 'photoPath': photoPath,
      if (photoUrl != null && photoUrl!.isNotEmpty) 'photoUrl': photoUrl,
      'bio': bio,
      'location': location,
      'role': role.name,
    };
  }

  String toJsonString() => jsonEncode(toJson());

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      uid: json['uid'] as String?,
      name: json['name'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      photoPath: json['photoPath'] as String?,
      photoUrl: json['photoUrl'] as String?,
      bio: json['bio'] as String? ?? '',
      location: json['location'] as String? ?? '',
      role: UserRole.fromClaim(json['role']),
    );
  }

  factory UserProfile.fromJsonString(String raw) {
    return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }
}
