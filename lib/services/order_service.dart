import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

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

  Stream<List<CafeOrder>> watchForRestaurant(String restaurantId) {
    return _db
        .collection('orders')
        .where('restaurantId', isEqualTo: restaurantId)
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

  Stream<List<CafeOrder>> watchArrivals(String restaurantId) {
    var primed = false;
    return _db
        .collection('orders')
        .where('restaurantId', isEqualTo: restaurantId)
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
    required String restaurantId,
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
        .where('restaurantId', isEqualTo: restaurantId)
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
    final restaurantId = cart.restaurantId;
    final restaurantName = cart.restaurantName;
    if (cafeteriaId == null ||
        cafeteriaName == null ||
        restaurantId == null ||
        restaurantName == null ||
        cart.lines.isEmpty) {
      throw OrderException('Your cart is empty.');
    }

    final now = DateTime.now();
    final counterId = dailyCounterId(restaurantId, now);
    final orderRef = _db.collection('orders').doc();
    final counterRef = _db.collection('counters').doc(counterId);
    final restaurantRef = _db.collection('restaurants').doc(restaurantId);
    final cafeRef = _db.collection('cafeterias').doc(cafeteriaId);
    final ticketRef = _db.collection('orderTickets').doc(orderRef.id);
    var token = 0;

    await _db.runTransaction((tx) async {
      final counterSnap = await tx.get(counterRef);
      final restaurantSnap = await tx.get(restaurantRef);
      final cafeSnap = await tx.get(cafeRef);
      if (!restaurantSnap.exists || !cafeSnap.exists) {
        throw OrderException('That restaurant is no longer available.');
      }
      final restaurantRaw = asStringMap(restaurantSnap.data());
      final placeId = readString(restaurantRaw, 'cafeteriaId');
      if (placeId != cafeteriaId) {
        throw OrderException('That restaurant is no longer available.');
      }
      final last = counterSnap.exists
          ? readInt(asStringMap(counterSnap.data()), 'lastToken')
          : 0;
      token = last + 1;
      final pickupStamp = pickupTime == null ? null : Timestamp.fromDate(pickupTime);
      final items = [for (final line in cart.lines) line.toOrderLine().toMap()];
      final counterData = <String, Object?>{
        'lastToken': token,
        'restaurantId': restaurantId,
        'cafeteriaId': cafeteriaId,
        'dateKey': counterId.substring(counterId.length - 8),
      };
      final orderData = <String, Object?>{
        'userId': user.id,
        'cafeteriaId': cafeteriaId,
        'cafeteriaName': cafeteriaName,
        'restaurantId': restaurantId,
        'restaurantName': restaurantName,
        'items': items,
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
      };
      final ticketData = <String, Object?>{
        'cafeteriaId': cafeteriaId,
        'restaurantId': restaurantId,
        'status': OrderStatus.pending.name,
        'pickupTime': pickupStamp,
      };
      debugPrint(
        'placeOrder authUid=${FirebaseAuth.instance.currentUser?.uid} '
        'userId=${user.id} role=${user.role.name}',
      );
      debugPrint('placeOrder counters/$counterId $counterData');
      debugPrint('placeOrder orders/${orderRef.id} $orderData');
      debugPrint('placeOrder orderTickets/${orderRef.id} $ticketData');
      tx.set(counterRef, counterData);
      tx.set(orderRef, orderData);
      tx.set(ticketRef, ticketData);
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
        .map(_mapTickets);
  }

  Stream<List<OrderTicket>> watchRestaurantTickets(String restaurantId) {
    return _db
        .collection('orderTickets')
        .where('restaurantId', isEqualTo: restaurantId)
        .snapshots()
        .map(_mapTickets);
  }

  List<OrderTicket> _mapTickets(QuerySnapshot<Map<String, dynamic>> snap) {
    final tickets = <OrderTicket>[];
    for (final doc in snap.docs) {
      final ticket = OrderTicket.fromMap(doc.id, asStringMap(doc.data()));
      if (ticket != null) tickets.add(ticket);
    }
    return tickets;
  }

  Future<List<CafeOrder>> fetchForRestaurant(
    String restaurantId,
    DateTime start,
    DateTime end,
  ) {
    return _db
        .collection('orders')
        .where('restaurantId', isEqualTo: restaurantId)
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThan: Timestamp.fromDate(end))
        .orderBy('createdAt')
        .get()
        .then(_mapOrders);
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
