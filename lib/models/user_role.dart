import '../core/constants/app_routes.dart';

enum UserRole {
  student,
  faculty,
  kitchen,
  owner,
  admin;

  static UserRole? parse(String? value) {
    for (final role in UserRole.values) {
      if (role.name == value) return role;
    }
    return null;
  }

  /// Students and faculty use the mobile ordering app.
  bool get isCampus => this == UserRole.student || this == UserRole.faculty;

  bool get isPortal =>
      this == UserRole.kitchen || this == UserRole.owner || this == UserRole.admin;

  String get label => switch (this) {
        UserRole.student => 'Student',
        UserRole.faculty => 'Faculty',
        UserRole.kitchen => 'Kitchen',
        UserRole.owner => 'Owner',
        UserRole.admin => 'Admin',
      };

  String get homePath => switch (this) {
        UserRole.student || UserRole.faculty => AppRoutes.studentHome,
        UserRole.kitchen => AppRoutes.kitchenHome,
        UserRole.owner => AppRoutes.ownerHome,
        UserRole.admin => AppRoutes.adminDashboard,
      };

  bool ownsPath(String path) => switch (this) {
        UserRole.student || UserRole.faculty => path.startsWith('/student'),
        UserRole.kitchen => path.startsWith('/kitchen'),
        UserRole.owner => path.startsWith('/owner') || path.startsWith('/kitchen'),
        UserRole.admin => path.startsWith('/admin'),
      };
}
