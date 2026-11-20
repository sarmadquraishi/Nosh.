import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/map_readers.dart';
import '../models/menu_item.dart';

class MenuService {
  MenuService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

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
}
