import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_user.dart';
import '../models/auth_session.dart';
import '../services/auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final sessionProvider = StreamProvider<AuthSession>((ref) {
  return ref.watch(authServiceProvider).watchSession();
});

final currentUserProvider = Provider<AppUser?>((ref) {
  final session = ref.watch(sessionProvider).value;
  return switch (session) {
    AuthSignedIn(:final user) => user,
    _ => null,
  };
});
