abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const missingProfile = '/missing-profile';
  static const sessionError = '/session-error';

  static const studentHome = '/student/home';
  static const studentOrders = '/student/orders';
  static const studentProfile = '/student/profile';
  static const kitchenHome = '/kitchen';
  static const adminDashboard = '/admin/dashboard';

  static String cafeteriaMenu(String id) => '$studentHome/cafeteria/$id';
}
