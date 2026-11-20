import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/map_readers.dart';
import '../models/cafeteria.dart';

class CafeteriaService {
  CafeteriaService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<List<Cafeteria>> watchAll() {
    return _db.collection('cafeterias').orderBy('name').snapshots().map((snap) {
      final cafeterias = <Cafeteria>[];
      for (final doc in snap.docs) {
        final cafeteria = Cafeteria.fromMap(doc.id, asStringMap(doc.data()));
        if (cafeteria != null) cafeterias.add(cafeteria);
      }
      return cafeterias;
    });
  }

  Stream<Cafeteria?> watchOne(String id) {
    return _db.collection('cafeterias').doc(id).snapshots().map((doc) {
      final raw = doc.data();
      if (!doc.exists || raw == null) return null;
      return Cafeteria.fromMap(doc.id, asStringMap(raw));
    });
  }
}
