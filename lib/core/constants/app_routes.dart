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
  static const checkout = '/student/checkout';
  static const portalLogin = '/portal-login';
  static const notAuthorized = '/not-authorized';
  static const kitchenHome = '/kitchen';
  static const kitchenScheduled = '/kitchen/scheduled';
  static const kitchenHistory = '/kitchen/history';
  static const kitchenMenu = '/kitchen/menu';
  static const kitchenItemNew = '/kitchen/menu/new';
  static const kitchenScan = '/kitchen/scan';
  static const ownerHome = '/owner';
  static const ownerOrders = '/owner/orders';
  static const ownerScheduled = '/owner/scheduled';
  static const ownerHistory = '/owner/history';
  static const ownerMenu = '/owner/menu';
  static const ownerItemNew = '/owner/menu/new';
  static const adminDashboard = '/admin/dashboard';
  static const adminCafeterias = '/admin/cafeterias';
  static const adminRestaurants = '/admin/restaurants';
  static const adminUsers = '/admin/users';

  static String cafeteriaMenu(String id) => '$studentHome/cafeteria/$id';

  static String restaurantMenu(String cafeteriaId, String restaurantId) =>
      '$studentHome/cafeteria/$cafeteriaId/restaurant/$restaurantId';

  static String kitchenItem(String id) => '$kitchenMenu/$id';

  static String ownerItem(String id) => '$ownerMenu/$id';

  static String ticket(String orderId) => '/student/ticket/$orderId';
}
