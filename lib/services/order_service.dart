import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/map_readers.dart';
import '../core/utils/order_codes.dart';
import '../models/app_user.dart';
import '../models/cafe_order.dart';
import '../models/cart.dart';
import '../models/order_status.dart';
import '../models/order_ticket.dart';

class OrderException implements Exception {
  OrderException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PlacedOrder {
  const PlacedOrder({required this.id, required this.tokenNo});

  final String id;
  final int tokenNo;
}

class OrderService {
  OrderService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<List<CafeOrder>> watchForUser(String userId) {
    return _db
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(_mapOrders);
  }

  Stream<List<CafeOrder>> watchForCafeteria(String cafeteriaId) {
    return _db
        .collection('orders')
        .where('cafeteriaId', isEqualTo: cafeteriaId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(_mapOrders);
  }

  Stream<List<CafeOrder>> watchArrivals(String cafeteriaId) {
    var primed = false;
    return _db
        .collection('orders')
        .where('cafeteriaId', isEqualTo: cafeteriaId)
        .snapshots()
        .map((snap) {
      if (!primed) {
        primed = true;
        return const <CafeOrder>[];
      }
      final arrivals = <CafeOrder>[];
      for (final change in snap.docChanges) {
        if (change.type != DocumentChangeType.added) continue;
        final raw = change.doc.data();
        if (raw == null) continue;
        final order = _orderFromDoc(change.doc);
        if (order != null && order.status == OrderStatus.pending) {
          arrivals.add(order);
        }
      }
      return arrivals;
    });
  }

  Future<CafeOrder?> fetchByScanCode({
    required String cafeteriaId,
    required String code,
  }) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) return null;
    final direct = await fetchOne(trimmed);
    if (direct != null) return direct;
    final token = int.tryParse(trimmed);
    if (token == null) return null;
    final snap = await _db
        .collection('orders')
        .where('cafeteriaId', isEqualTo: cafeteriaId)
        .orderBy('createdAt', descending: true)
        .limit(40)
        .get();
    for (final doc in snap.docs) {
      final order = _orderFromDoc(doc);
      if (order != null && order.tokenNo == token) return order;
    }
    return null;
  }

  Future<CafeOrder?> fetchOne(String id) async {
    final doc = await _db.collection('orders').doc(id).get();
    return _orderFromDoc(doc);
  }

  Stream<CafeOrder?> watchOne(String id) {
    return _db.collection('orders').doc(id).snapshots().map(_orderFromDoc);
  }

  Future<PlacedOrder> placeOrder({
    required AppUser user,
    required CartState cart,
    DateTime? pickupTime,
  }) async {
    final cafeteriaId = cart.cafeteriaId;
    final cafeteriaName = cart.cafeteriaName;
    if (cafeteriaId == null || cafeteriaName == null || cart.lines.isEmpty) {
      throw OrderException('Your cart is empty.');
    }

    final now = DateTime.now();
    final counterId = dailyCounterId(cafeteriaId, now);
    final orderRef = _db.collection('orders').doc();
    final counterRef = _db.collection('counters').doc(counterId);
    final cafeRef = _db.collection('cafeterias').doc(cafeteriaId);
    final ticketRef = _db.collection('orderTickets').doc(orderRef.id);
    var token = 0;

    await _db.runTransaction((tx) async {
      final counterSnap = await tx.get(counterRef);
      final cafeSnap = await tx.get(cafeRef);
      if (!cafeSnap.exists) {
        throw OrderException('That cafeteria is no longer available.');
      }
      final last = counterSnap.exists
          ? readInt(asStringMap(counterSnap.data()), 'lastToken')
          : 0;
      token = last + 1;
      tx.set(counterRef, {
        'lastToken': token,
        'cafeteriaId': cafeteriaId,
        'dateKey': counterId.substring(counterId.length - 8),
      });
      final pickupStamp = pickupTime == null ? null : Timestamp.fromDate(pickupTime);
      tx.set(orderRef, {
        'userId': user.id,
        'cafeteriaId': cafeteriaId,
        'cafeteriaName': cafeteriaName,
        'items': [for (final line in cart.lines) line.toOrderLine().toMap()],
        'total': cart.total,
        'status': OrderStatus.pending.name,
        'tokenNo': token,
        'counterId': counterId,
        'pickupTime': pickupStamp,
        'createdAt': FieldValue.serverTimestamp(),
        'notes': cart.notes.trim(),
        'preparingAt': null,
        'readyAt': null,
        'collectedAt': null,
      });
      tx.set(ticketRef, {
        'cafeteriaId': cafeteriaId,
        'status': OrderStatus.pending.name,
        'pickupTime': pickupStamp,
      });
    });

    return PlacedOrder(id: orderRef.id, tokenNo: token);
  }

  Future<void> cancel(String orderId) {
    return updateStatus(orderId, OrderStatus.cancelled, onlyFrom: OrderStatus.pending);
  }

  Future<void> updateStatus(
    String orderId,
    OrderStatus next, {
    OrderStatus? onlyFrom,
  }) async {
    final orderRef = _db.collection('orders').doc(orderId);
    final ticketRef = _db.collection('orderTickets').doc(orderId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(orderRef);
      final ticketSnap = await tx.get(ticketRef);
      final raw = snap.data();
      if (!snap.exists || raw == null) {
        throw OrderException('That order could not be found.');
      }
      final data = asStringMap(raw);
      final current = OrderStatus.parse(readString(data, 'status'));
      if (current == null) throw OrderException('That order could not be found.');
      if (onlyFrom != null && current != onlyFrom) {
        throw OrderException('This order can no longer be changed.');
      }
      if (current == next) return;

      final patch = <String, Object?>{'status': next.name};
      final stamp = FieldValue.serverTimestamp();
      if (next == OrderStatus.preparing) patch['preparingAt'] = stamp;
      if (next == OrderStatus.ready) patch['readyAt'] = stamp;
      if (next == OrderStatus.collected) patch['collectedAt'] = stamp;
      tx.update(orderRef, patch);
      if (ticketSnap.exists) {
        tx.update(ticketRef, {'status': next.name});
      }
    });
  }

  CafeOrder? _orderFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final raw = doc.data();
    if (!doc.exists || raw == null) return null;
    final data = asStringMap(raw);
    final pending = doc.metadata.hasPendingWrites && data['createdAt'] is! Timestamp;
    return CafeOrder.fromMap(doc.id, data, createdAtIsPending: pending);
  }

  List<CafeOrder> _mapOrders(QuerySnapshot<Map<String, dynamic>> snap) {
    final orders = <CafeOrder>[];
    for (final doc in snap.docs) {
      final order = _orderFromDoc(doc);
      if (order != null) orders.add(order);
    }
    orders.sort((a, b) => compareOrders(a, b, newestFirst: true));
    return orders;
  }

  Stream<List<OrderTicket>> watchTickets(String cafeteriaId) {
    return _db
        .collection('orderTickets')
        .where('cafeteriaId', isEqualTo: cafeteriaId)
        .snapshots()
        .map((snap) {
      final tickets = <OrderTicket>[];
      for (final doc in snap.docs) {
        final ticket = OrderTicket.fromMap(doc.id, asStringMap(doc.data()));
        if (ticket != null) tickets.add(ticket);
      }
      return tickets;
    });
  }

  Future<List<CafeOrder>> fetchSince(DateTime start, DateTime end) {
    return _db
        .collection('orders')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThan: Timestamp.fromDate(end))
        .orderBy('createdAt')
        .get()
        .then(_mapOrders);
  }
}
