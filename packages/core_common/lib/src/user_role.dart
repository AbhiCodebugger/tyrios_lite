enum UserRole {
  rep,
  manager;

  bool get isManger => this == UserRole.manager;

  static UserRole? fromClaim(String? claim) {
    switch (claim?.trim().toLowerCase()) {
      case 'rep':
        return UserRole.rep;
      case 'manager':
        return UserRole.manager;
      default:
        return null;
    }
  }
}
