import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/missing_profile_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/student/screens/student_shell.dart';
import '../../models/user_role.dart';
import '../../providers/session_provider.dart';
import '../../providers/session_stream_provider.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final asyncSession = ref.read(sessionProvider);
      final path = state.uri.path;
      final onAuthPage = path == '/login' ||
          path == '/register' ||
          path == '/forgot-password';

      if (asyncSession.isLoading) {
        return path == '/splash' ? null : '/splash';
      }
      if (asyncSession.hasError) {
        return onAuthPage ? null : '/login';
      }

      final session = asyncSession.requireValue;
      return switch (session) {
        AuthSignedOut() => onAuthPage ? null : '/login',
        AuthMissingProfile() =>
          path == '/missing-profile' ? null : '/missing-profile',
        AuthSignedIn(:final role) => _roleRedirect(role, path, onAuthPage),
      };
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/missing-profile',
        builder: (_, _) => const MissingProfileScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return StudentShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/student/home',
                builder: (_, _) => const _RolePlaceholder(
                  title: 'Home',
                  message: 'Cafeterias will show up here.',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/student/orders',
                builder: (_, _) => const _RolePlaceholder(
                  title: 'Orders',
                  message: 'Your tickets will show up here.',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/student/profile',
                builder: (_, _) => const _RolePlaceholder(
                  title: 'Profile',
                  message: 'Account details will show up here.',
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/kitchen',
        builder: (_, _) => const _RoleScaffold(
          title: 'Kitchen',
          message: 'The live order board will show up here.',
        ),
      ),
      GoRoute(
        path: '/admin/dashboard',
        builder: (_, _) => const _RoleScaffold(
          title: 'Admin',
          message: 'The dashboard will show up here.',
        ),
      ),
    ],
  );
});

String? _roleRedirect(UserRole role, String path, bool onAuthPage) {
  final entering = path == '/splash' || path == '/missing-profile' || onAuthPage;
  if (entering || !role.ownsPath(path)) return role.homePath;
  return null;
}

class _RolePlaceholder extends StatelessWidget {
  const _RolePlaceholder({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: text.headlineMedium),
            const SizedBox(height: 8),
            Text(
              message,
              style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleScaffold extends StatelessWidget {
  const _RoleScaffold({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: _RolePlaceholder(title: title, message: message),
    );
  }
}
