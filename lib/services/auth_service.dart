import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';
import '../models/auth_session.dart';
import '../models/user_role.dart';

/// Firebase Auth plus the `users/{uid}` profile. No UI lives here.
class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Stream<AuthSession> watchSession() {
    return _auth.authStateChanges().asyncExpand((firebaseUser) {
      if (firebaseUser == null) {
        return Stream<AuthSession>.value(const AuthSignedOut());
      }
      return _db.collection('users').doc(firebaseUser.uid).snapshots().map(
        (doc) => _sessionFromDoc(firebaseUser, doc),
      );
    });
  }

  /// Profile stream. Null when signed out or the user document is missing.
  Stream<AppUser?> watchCurrentUser() {
    return watchSession().map((session) {
      return switch (session) {
        AuthSignedIn(:final user) => user,
        _ => null,
      };
    });
  }

  Future<void> signUpMember({
    required String name,
    required String regNo,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    if (!role.isCampus) {
      throw FirebaseAuthException(
        code: 'operation-not-allowed',
        message: 'Only students and faculty can register in the app.',
      );
    }
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final uid = credential.user?.uid;
    if (uid == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Account was not created.',
      );
    }
    try {
      await _db.collection('users').doc(uid).set({
        'name': name.trim(),
        'regNo': regNo.trim().toUpperCase(),
        'email': email.trim(),
        'role': role.name,
        'cafeteriaId': null,
        'restaurantId': null,
        'fcmToken': null,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      await credential.user?.delete();
      rethrow;
    }
  }

  Future<void> signIn({required String email, required String password}) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> passwordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> updateFcmToken(String uid, String? token) {
    return _db.collection('users').doc(uid).update({'fcmToken': token});
  }

  AuthSession _sessionFromDoc(User firebaseUser, DocumentSnapshot<Object?> doc) {
    final raw = doc.data();
    if (!doc.exists || raw is! Map) {
      return AuthMissingProfile(email: firebaseUser.email ?? '');
    }
    final data = <String, Object?>{};
    for (final entry in raw.entries) {
      final key = entry.key;
      if (key is String) data[key] = entry.value as Object?;
    }
    final profile = AppUser.fromMap(doc.id, data);
    if (profile == null) {
      return AuthMissingProfile(email: firebaseUser.email ?? '');
    }
    return AuthSignedIn(profile);
  }
}
