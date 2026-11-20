import '../../models/user_role.dart';

/// Session seen by the router. Phase 1 replaces the stub stream with Firebase.
sealed class AuthSession {
  const AuthSession();
}

class AuthSignedOut extends AuthSession {
  const AuthSignedOut();
}

class AuthMissingProfile extends AuthSession {
  const AuthMissingProfile({required this.email});

  final String email;
}

class AuthSignedIn extends AuthSession {
  const AuthSignedIn({required this.role});

  final UserRole role;
}
