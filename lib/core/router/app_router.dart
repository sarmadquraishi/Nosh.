import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/screens/admin_shell.dart';
import '../../features/admin/screens/cafeterias_admin_screen.dart';
import '../../features/admin/screens/dashboard_screen.dart';
import '../../features/admin/screens/restaurants_admin_screen.dart';
import '../../features/admin/screens/users_admin_screen.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/missing_profile_screen.dart';
import '../../features/auth/screens/not_authorized_screen.dart';
import '../../features/auth/screens/portal_login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/session_error_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/kitchen/screens/kitchen_history_screen.dart';
import '../../features/kitchen/screens/kitchen_home_screen.dart';
import '../../features/kitchen/screens/kitchen_portal_shell.dart';
import '../../features/kitchen/screens/kitchen_scan_screen.dart';
import '../../features/kitchen/screens/kitchen_scheduled_screen.dart';
import '../../features/kitchen/screens/menu_item_form_screen.dart';
import '../../features/kitchen/screens/restaurant_menu_page.dart';
import '../../features/owner/screens/owner_home_screen.dart';
import '../../features/owner/screens/owner_portal_shell.dart';
import '../../features/student/screens/cafeteria_menu_screen.dart';
import '../../features/student/screens/checkout_screen.dart';
import '../../features/student/screens/orders_screen.dart';
import '../../features/student/screens/profile_screen.dart';
import '../../features/student/screens/restaurant_list_screen.dart';
import '../../features/student/screens/student_home_screen.dart';
import '../../features/student/screens/student_shell.dart';
import '../../features/student/screens/ticket_screen.dart';
import '../../models/auth_session.dart';
import '../../models/user_role.dart';
import '../../providers/auth_provider.dart';
import '../constants/app_routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final asyncSession = ref.read(sessionProvider);
      final path = state.uri.path;
      final onAuthPage = path == AppRoutes.login ||
          path == AppRoutes.register ||
          path == AppRoutes.forgotPassword ||
          path == AppRoutes.portalLogin;

      if (asyncSession.isLoading) {
        return path == AppRoutes.splash ? null : AppRoutes.splash;
      }
      if (asyncSession.hasError) {
        return path == AppRoutes.sessionError ? null : AppRoutes.sessionError;
      }

      final session = asyncSession.requireValue;
      return switch (session) {
        AuthSignedOut() => onAuthPage ? null : AppRoutes.login,
        AuthMissingProfile() =>
          path == AppRoutes.missingProfile ? null : AppRoutes.missingProfile,
        AuthSignedIn(:final user) => _roleRedirect(user.role, path, onAuthPage),
      };
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.missingProfile,
        builder: (_, _) => const MissingProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.sessionError,
        builder: (_, _) => const SessionErrorScreen(),
      ),
      GoRoute(
        path: AppRoutes.portalLogin,
        builder: (_, _) => const PortalLoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.notAuthorized,
        builder: (_, _) => const NotAuthorizedScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return StudentShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.studentHome,
                builder: (_, _) => const StudentHomeScreen(),
                routes: [
                  GoRoute(
                    path: 'cafeteria/:id',
                    builder: (_, state) => RestaurantListScreen(
                      cafeteriaId: state.pathParameters['id'] ?? '',
                    ),
                    routes: [
                      GoRoute(
                        path: 'restaurant/:restaurantId',
                        builder: (_, state) => RestaurantMenuScreen(
                          restaurantId: state.pathParameters['restaurantId'] ?? '',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.studentOrders,
                builder: (_, _) => const OrdersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.studentProfile,
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.kitchenScan,
        parentNavigatorKey: rootKey,
        builder: (_, _) => const KitchenScanScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return KitchenPortalShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.kitchenHome,
                builder: (_, _) => const KitchenHomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.kitchenScheduled,
                builder: (_, _) => const KitchenScheduledScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.kitchenHistory,
                builder: (_, _) => const KitchenHistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.kitchenMenu,
                builder: (_, _) => const RestaurantMenuPage(basePath: AppRoutes.kitchenMenu),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (_, _) => const MenuItemFormScreen(),
                  ),
                  GoRoute(
                    path: ':itemId',
                    builder: (_, state) => MenuItemFormScreen(
                      itemId: state.pathParameters['itemId'],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.checkout,
        parentNavigatorKey: rootKey,
        builder: (_, _) => const CheckoutScreen(),
      ),
      GoRoute(
        path: '/student/ticket/:orderId',
        parentNavigatorKey: rootKey,
        builder: (_, state) => TicketScreen(
          orderId: state.pathParameters['orderId'] ?? '',
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return OwnerPortalShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.ownerHome,
                builder: (_, _) => const OwnerHomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.ownerOrders,
                builder: (_, _) => const KitchenHomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.ownerScheduled,
                builder: (_, _) => const KitchenScheduledScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.ownerHistory,
                builder: (_, _) => const KitchenHistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.ownerMenu,
                builder: (_, _) => const RestaurantMenuPage(basePath: AppRoutes.ownerMenu),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (_, _) => const MenuItemFormScreen(),
                  ),
                  GoRoute(
                    path: ':itemId',
                    builder: (_, state) => MenuItemFormScreen(
                      itemId: state.pathParameters['itemId'],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AdminShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminDashboard,
                builder: (_, _) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminCafeterias,
                builder: (_, _) => const CafeteriasAdminScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminRestaurants,
                builder: (_, _) => const RestaurantsAdminScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminUsers,
                builder: (_, _) => const UsersAdminScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

String? _roleRedirect(UserRole role, String path, bool onAuthPage) {
  if (path == AppRoutes.notAuthorized) return null;
  final entering = path == AppRoutes.splash ||
      path == AppRoutes.missingProfile ||
      path == AppRoutes.sessionError ||
      onAuthPage;
  if (entering) return role.homePath;
  if (!role.ownsPath(path)) return AppRoutes.notAuthorized;
  return null;
}
