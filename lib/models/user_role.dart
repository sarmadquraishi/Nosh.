enum UserRole {
  student,
  kitchen,
  admin;

  static UserRole? parse(String? value) {
    for (final role in UserRole.values) {
      if (role.name == value) return role;
    }
    return null;
  }

  String get homePath => switch (this) {
        UserRole.student => '/student/home',
        UserRole.kitchen => '/kitchen',
        UserRole.admin => '/admin/dashboard',
      };

  bool ownsPath(String path) => switch (this) {
        UserRole.student => path.startsWith('/student'),
        UserRole.kitchen => path.startsWith('/kitchen'),
        UserRole.admin => path.startsWith('/admin'),
      };
}
