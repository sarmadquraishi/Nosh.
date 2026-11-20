import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'session_provider.dart';

/// Signed-out stub so the redirect guard can be exercised before Firebase auth.
final sessionProvider = StreamProvider<AuthSession>((ref) async* {
  yield const AuthSignedOut();
});
