import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/map_readers.dart';
import '../models/restaurant.dart';

class RestaurantService {
  RestaurantService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<List<Restaurant>> watchAll() {
    return _db.collection('restaurants').orderBy('name').snapshots().map((snap) {
      final restaurants = <Restaurant>[];
      for (final doc in snap.docs) {
        final restaurant = Restaurant.fromMap(doc.id, asStringMap(doc.data()));
        if (restaurant != null) restaurants.add(restaurant);
      }
      return restaurants;
    });
  }

  Stream<List<Restaurant>> watchForCafeteria(String cafeteriaId) {
    return _db
        .collection('restaurants')
        .where('cafeteriaId', isEqualTo: cafeteriaId)
        .snapshots()
        .map((snap) {
      final restaurants = <Restaurant>[];
      for (final doc in snap.docs) {
        final restaurant = Restaurant.fromMap(doc.id, asStringMap(doc.data()));
        if (restaurant != null) restaurants.add(restaurant);
      }
      restaurants.sort((a, b) => a.name.compareTo(b.name));
      return restaurants;
    });
  }

  Stream<Restaurant?> watchOne(String id) {
    return _db.collection('restaurants').doc(id).snapshots().map((doc) {
      final raw = doc.data();
      if (!doc.exists || raw == null) return null;
      return Restaurant.fromMap(doc.id, asStringMap(raw));
    });
  }

  Future<Restaurant> create(Restaurant draft) async {
    final doc = _db.collection('restaurants').doc();
    final created = Restaurant(
      id: doc.id,
      cafeteriaId: draft.cafeteriaId,
      name: draft.name,
      description: draft.description,
      imageUrl: draft.imageUrl,
      isOpen: draft.isOpen,
      openMinutes: draft.openMinutes,
      closeMinutes: draft.closeMinutes,
      avgPrepMinutes: draft.avgPrepMinutes,
      ownerId: draft.ownerId,
    );
    await doc.set(created.toMap());
    return created;
  }

  Future<void> save(Restaurant restaurant) {
    return _db.collection('restaurants').doc(restaurant.id).set(restaurant.toMap());
  }

  Future<void> setOpen(String restaurantId, bool isOpen) {
    return _db.collection('restaurants').doc(restaurantId).update({'isOpen': isOpen});
  }
}
