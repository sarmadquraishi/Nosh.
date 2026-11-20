import '../core/constants/app_routes.dart';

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

  String get label => switch (this) {
        UserRole.student => 'Student',
        UserRole.kitchen => 'Kitchen',
        UserRole.admin => 'Admin',
      };

  String get homePath => switch (this) {
        UserRole.student => AppRoutes.studentHome,
        UserRole.kitchen => AppRoutes.kitchenHome,
        UserRole.admin => AppRoutes.adminDashboard,
      };

  bool ownsPath(String path) => switch (this) {
        UserRole.student => path.startsWith('/student'),
        UserRole.kitchen => path.startsWith('/kitchen'),
        UserRole.admin => path.startsWith('/admin'),
      };
}
