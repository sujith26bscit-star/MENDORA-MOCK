import 'dart:convert';

class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
    required this.phone,
    required this.createdAt,
    this.photoPath,
    this.bio = '',
    this.location = '',
  });

  final String name;
  final String email;
  final String phone;
  final DateTime createdAt;
  final String? photoPath;
  final String bio;
  final String location;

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
    String? name,
    String? email,
    String? phone,
    DateTime? createdAt,
    String? photoPath,
    bool clearPhoto = false,
    String? bio,
    String? location,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      createdAt: createdAt ?? this.createdAt,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      bio: bio ?? this.bio,
      location: location ?? this.location,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'createdAt': createdAt.toIso8601String(),
      if (photoPath != null && photoPath!.isNotEmpty) 'photoPath': photoPath,
      'bio': bio,
      'location': location,
    };
  }

  String toJsonString() => jsonEncode(toJson());

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      name: json['name'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      photoPath: json['photoPath'] as String?,
      bio: json['bio'] as String? ?? '',
      location: json['location'] as String? ?? '',
    );
  }

  factory UserProfile.fromJsonString(String raw) {
    return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }
}
