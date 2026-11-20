import 'app_user.dart';

/// What the router knows about the signed-in person.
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
  const AuthSignedIn(this.user);

  final AppUser user;
}
