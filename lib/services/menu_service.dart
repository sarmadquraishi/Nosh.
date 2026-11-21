import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/map_readers.dart';
import '../models/menu_item.dart';

class MenuService {
  MenuService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<List<MenuItem>> watchForRestaurant(String restaurantId) {
    return _db
        .collection('menuItems')
        .where('restaurantId', isEqualTo: restaurantId)
        .snapshots()
        .map(_mapItems);
  }

  Stream<List<MenuItem>> watchForCafeteria(String cafeteriaId) {
    return _db
        .collection('menuItems')
        .where('cafeteriaId', isEqualTo: cafeteriaId)
        .snapshots()
        .map((snap) {
      final items = <MenuItem>[];
      for (final doc in snap.docs) {
        final item = MenuItem.fromMap(doc.id, asStringMap(doc.data()));
        if (item != null) items.add(item);
      }
      return items;
    });
  }

  Future<MenuItem?> fetchOne(String id) async {
    final doc = await _db.collection('menuItems').doc(id).get();
    final raw = doc.data();
    if (!doc.exists || raw == null) return null;
    return MenuItem.fromMap(doc.id, asStringMap(raw));
  }

  Stream<List<MenuItem>> watchAll() {
    return _db.collection('menuItems').snapshots().map(_mapItems);
  }

  Future<void> create(MenuItem draft) async {
    final doc = _db.collection('menuItems').doc();
    await doc.set(
      MenuItem(
        id: doc.id,
        cafeteriaId: draft.cafeteriaId,
        restaurantId: draft.restaurantId,
        name: draft.name,
        description: draft.description,
        category: draft.category,
        price: draft.price,
        isVeg: draft.isVeg,
        isAvailable: draft.isAvailable,
        imageUrl: draft.imageUrl,
      ).toMap(),
    );
  }

  Future<void> updateItem(MenuItem item) {
    return _db.collection('menuItems').doc(item.id).set(item.toMap());
  }

  Future<void> deleteItem(String id) {
    return _db.collection('menuItems').doc(id).delete();
  }

  List<MenuItem> _mapItems(QuerySnapshot<Map<String, dynamic>> snap) {
    final items = <MenuItem>[];
    for (final doc in snap.docs) {
      final item = MenuItem.fromMap(doc.id, asStringMap(doc.data()));
      if (item != null) items.add(item);
    }
    return items;
  }
}
