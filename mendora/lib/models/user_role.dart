enum UserRole {
  user,
  moderator,
  admin;

  static UserRole fromClaim(Object? raw) {
    switch (raw?.toString().toLowerCase().trim()) {
      case 'admin':
        return UserRole.admin;
      case 'moderator':
      case 'mod':
        return UserRole.moderator;
      default:
        return UserRole.user;
    }
  }

  String get label => switch (this) {
        UserRole.admin => 'Admin',
        UserRole.moderator => 'Moderator',
        UserRole.user => 'Member',
      };

  bool get canAccessAdminPortal =>
      this == UserRole.admin || this == UserRole.moderator;

  bool get canVerifyLocalRepairs =>
      this == UserRole.admin || this == UserRole.moderator;

  bool get canModerateComments =>
      this == UserRole.admin || this == UserRole.moderator;

  bool get canDeleteRecommendations => this == UserRole.admin;

  bool get canBroadcastNotifications => this == UserRole.admin;
}
