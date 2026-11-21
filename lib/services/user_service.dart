import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/map_readers.dart';
import '../models/app_user.dart';
import '../models/user_role.dart';

class UserService {
  UserService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<List<AppUser>> watchAll() {
    return _db.collection('users').orderBy('name').snapshots().map(_mapUsers);
  }

  Stream<List<AppUser>> watchKitchen(String restaurantId) {
    return _db
        .collection('users')
        .where('restaurantId', isEqualTo: restaurantId)
        .where('role', isEqualTo: UserRole.kitchen.name)
        .snapshots()
        .map(_mapUsers);
  }

  Future<void> assignRole({
    required String uid,
    required UserRole role,
    String? restaurantId,
  }) {
    return _db.collection('users').doc(uid).update({
      'role': role.name,
      'restaurantId': role == UserRole.kitchen || role == UserRole.owner
          ? restaurantId
          : null,
    });
  }

  List<AppUser> _mapUsers(QuerySnapshot<Map<String, dynamic>> snap) {
    final users = <AppUser>[];
    for (final doc in snap.docs) {
      final user = AppUser.fromMap(doc.id, asStringMap(doc.data()));
      if (user != null) users.add(user);
    }
    users.sort((a, b) => a.name.compareTo(b.name));
    return users;
  }
}
