import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/checkout_limits.dart';
import '../core/utils/checkout_guard.dart';
import '../core/utils/checkout_plan.dart';
import '../core/utils/map_readers.dart';
import '../core/utils/order_codes.dart';
import '../core/utils/payment_flow.dart';
import '../core/utils/pickup_code.dart';
import '../core/utils/pickup_time.dart';
import '../models/app_user.dart';
import '../models/cafe_order.dart';
import '../models/cart.dart';
import '../models/menu_item.dart';
import '../models/order_status.dart';
import '../models/order_ticket.dart';
import '../models/payment.dart';
import '../models/restaurant.dart';

class OrderException implements Exception {
  OrderException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PlacedOrder {
  const PlacedOrder({
    required this.id,
    required this.tokenNo,
    required this.restaurantId,
    required this.restaurantName,
    required this.orderGroupId,
  });

  final String id;
  final int tokenNo;
  final String restaurantId;
  final String restaurantName;
  final String orderGroupId;
}

class PlacedCheckout {
  const PlacedCheckout({required this.orderGroupId, required this.orders});

  final String orderGroupId;
  final List<PlacedOrder> orders;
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

  Future<PlacedCheckout> placeOrder({
    required AppUser user,
    required CartState cart,
    required PaymentMethod paymentMethod,
    DateTime? pickupTime,
    String paymentRef = '',
  }) async {
    final groups = cart.groups;
    if (groups.isEmpty) throw OrderException('Your cart is empty.');
    if (groups.length > maxRestaurantsPerCheckout) {
      throw OrderException(
        'Checkout can include at most $maxRestaurantsPerCheckout restaurants.',
      );
    }
    for (final group in groups) {
      if (group.restaurantId.isEmpty ||
          group.restaurantName.trim().isEmpty ||
          group.cafeteriaId.isEmpty ||
          group.cafeteriaName.trim().isEmpty ||
          group.lines.isEmpty) {
        throw OrderException('Your cart is missing a restaurant.');
      }
    }

    final now = DateTime.now();
    final orderGroupId = _db.collection('orders').doc().id;
    final pickupStamp = pickupTime == null ? null : Timestamp.fromDate(pickupTime);
    final slots = <_CheckoutSlot>[
      for (final group in groups)
        _CheckoutSlot(
          group: group,
          counterRef: _db.collection('counters').doc(dailyCounterId(group.restaurantId, now)),
          restaurantRef: _db.collection('restaurants').doc(group.restaurantId),
          cafeRef: _db.collection('cafeterias').doc(group.cafeteriaId),
          orderRef: _db.collection('orders').doc(),
          menuRefs: [
            for (final line in group.lines) _db.collection('menuItems').doc(line.item.id),
          ],
        ),
    ];

    final placed = await _db.runTransaction((tx) async {
      for (final slot in slots) {
        slot.counterSnap = await tx.get(slot.counterRef);
        slot.restaurantSnap = await tx.get(slot.restaurantRef);
        slot.cafeSnap = await tx.get(slot.cafeRef);
        slot.menuSnaps = [for (final ref in slot.menuRefs) await tx.get(ref)];
      }

      final lastTokens = <String, int>{};
      for (final slot in slots) {
        _requireOpenRestaurant(slot, now, pickupTime);
        _requireAvailableMenu(slot);
        final counterSnap = slot.counterSnap;
        lastTokens[slot.group.restaurantId] = counterSnap != null && counterSnap.exists
            ? readInt(asStringMap(counterSnap.data()), 'lastToken')
            : 0;
      }

      final plans = planCheckout(
        groups: groups,
        lastTokenByRestaurant: lastTokens,
        now: now,
        orderGroupId: orderGroupId,
      );
      final planByRestaurant = {for (final plan in plans) plan.restaurantId: plan};
      final written = <PlacedOrder>[];

      for (final slot in slots) {
        final plan = planByRestaurant[slot.group.restaurantId];
        if (plan == null) throw OrderException('Your cart is missing a restaurant.');
        final counterData = <String, Object?>{
          'lastToken': plan.tokenNo,
          'restaurantId': plan.restaurantId,
          'cafeteriaId': plan.cafeteriaId,
          'dateKey': plan.counterId.substring(plan.counterId.length - 8),
        };
        final orderData = <String, Object?>{
          'userId': user.id,
          'cafeteriaId': plan.cafeteriaId,
          'cafeteriaName': plan.cafeteriaName,
          'restaurantId': plan.restaurantId,
          'restaurantName': plan.restaurantName,
          'orderGroupId': plan.orderGroupId,
          'items': [for (final line in plan.lines) line.toOrderLine().toMap()],
          'total': plan.total,
          'status': OrderStatus.pending.name,
          'tokenNo': plan.tokenNo,
          'counterId': plan.counterId,
          'pickupTime': pickupStamp,
          'createdAt': FieldValue.serverTimestamp(),
          'notes': cart.notes.trim(),
          'preparingAt': null,
          'readyAt': null,
          'collectedAt': null,
          'paymentMethod': paymentMethod.name,
          'paymentStatus': initialPaymentStatus(paymentMethod).wire,
          'paymentRef': paymentRef,
          'paidAt': paymentMethod == PaymentMethod.online && paymentRef.isNotEmpty
              ? Timestamp.fromDate(now)
              : null,
          'refundNote': '',
          'paymentRejectReason': '',
          'enteredPickupCode': '',
        };
        final ticketData = <String, Object?>{
          'cafeteriaId': plan.cafeteriaId,
          'restaurantId': plan.restaurantId,
          'status': OrderStatus.pending.name,
          'pickupTime': pickupStamp,
        };
        final code = newPickupCode(Random.secure());
        final ticketRef = _db.collection('orderTickets').doc(slot.orderRef.id);
        final secretRef = _db.collection('orderSecrets').doc(slot.orderRef.id);
        tx.set(slot.counterRef, counterData);
        tx.set(slot.orderRef, orderData);
        tx.set(ticketRef, ticketData);
        tx.set(secretRef, {
          'userId': user.id,
          'restaurantId': plan.restaurantId,
          'pickupCode': code,
        });
        written.add(
          PlacedOrder(
            id: slot.orderRef.id,
            tokenNo: plan.tokenNo,
            restaurantId: plan.restaurantId,
            restaurantName: plan.restaurantName,
            orderGroupId: plan.orderGroupId,
          ),
        );
      }
      return written;
    });

    return PlacedCheckout(orderGroupId: orderGroupId, orders: placed);
  }

  void _requireOpenRestaurant(_CheckoutSlot slot, DateTime now, DateTime? pickupTime) {
    final restaurantSnap = slot.restaurantSnap;
    final cafeSnap = slot.cafeSnap;
    final restaurant = restaurantSnap == null || !restaurantSnap.exists
        ? null
        : Restaurant.fromMap(restaurantSnap.id, asStringMap(restaurantSnap.data()));
    if (restaurant == null ||
        cafeSnap == null ||
        !cafeSnap.exists ||
        restaurant.cafeteriaId != slot.group.cafeteriaId) {
      throw OrderException('${slot.group.restaurantName} is no longer available.');
    }
    if (pickupTime == null) {
      if (restaurantClosedNow(
        isOpen: restaurant.isOpen,
        openMinutes: restaurant.openMinutes,
        closeMinutes: restaurant.closeMinutes,
        now: now,
      )) {
        throw OrderException('${slot.group.restaurantName} is closed.');
      }
      return;
    }
    final problem = pickupProblem(
      pickup: pickupTime,
      now: now,
      isOpen: restaurant.isOpen,
      openMinutes: restaurant.openMinutes,
      closeMinutes: restaurant.closeMinutes,
    );
    if (problem != null) {
      throw OrderException('${slot.group.restaurantName}: $problem');
    }
  }

  void _requireAvailableMenu(_CheckoutSlot slot) {
    final lines = slot.group.lines;
    if (slot.menuSnaps.length != lines.length) {
      throw OrderException('A dish in ${slot.group.restaurantName} is no longer available.');
    }
    for (var index = 0; index < lines.length; index++) {
      final line = lines[index];
      final snap = slot.menuSnaps[index];
      final item = snap.exists ? MenuItem.fromMap(snap.id, asStringMap(snap.data())) : null;
      if (item == null || !item.isAvailable || item.restaurantId != slot.group.restaurantId) {
        throw OrderException(
          '${line.item.name} at ${slot.group.restaurantName} is no longer available.',
        );
      }
    }
  }

  Future<void> cancel(String orderId, {String? refundNote}) {
    return updateStatus(
      orderId,
      OrderStatus.cancelled,
      onlyFrom: OrderStatus.pending,
      refundNote: refundNote,
    );
  }

  Future<void> markAwaitingVerification(List<String> orderIds) async {
    if (orderIds.isEmpty) return;
    final batch = _db.batch();
    for (final id in orderIds) {
      batch.update(_db.collection('orders').doc(id), {
        'paymentStatus': PaymentStatus.awaitingVerification.wire,
        'paymentRejectReason': '',
      });
    }
    await batch.commit();
  }

  Future<void> savePaymentProof({
    required String orderGroupId,
    required String userId,
    required List<String> orderIds,
    required List<String> restaurantIds,
    required String imageBase64,
    required int amount,
    required String method,
  }) async {
    await _db.collection('paymentProofs').doc(orderGroupId).set({
      'userId': userId,
      'orderGroupId': orderGroupId,
      'orderIds': orderIds,
      'restaurantIds': restaurantIds,
      'imageBase64': imageBase64,
      'amount': amount,
      'method': method,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<String?> watchPickupCode(String orderId) {
    return _db.collection('orderSecrets').doc(orderId).snapshots().map((doc) {
      final code = doc.data()?['pickupCode'];
      if (code is! String || !RegExp(r'^\d{4}$').hasMatch(code)) return null;
      return code;
    });
  }

  Future<void> markCollected({
    required CafeOrder order,
    required String staffRestaurantId,
    required String code,
    required bool cashReceivedChecked,
  }) async {
    final block = collectBlock(
      staffRestaurantId: staffRestaurantId,
      order: order,
      cashReceivedChecked: cashReceivedChecked,
      locked: false,
    );
    if (block != null) throw OrderException(collectBlockMessage(block));
    if (!RegExp(r'^\d{4}$').hasMatch(code)) {
      throw OrderException('Enter the 4-digit code.');
    }
    final receiveCash = order.paymentMethod == PaymentMethod.counter &&
        order.paymentStatus == PaymentStatus.cashDue &&
        cashReceivedChecked;
    final orderRef = _db.collection('orders').doc(order.id);
    final ticketRef = _db.collection('orderTickets').doc(order.id);
    try {
      await _db.runTransaction((tx) async {
        final snap = await tx.get(orderRef);
        final ticketSnap = await tx.get(ticketRef);
        if (!snap.exists) throw OrderException('That order could not be found.');
        final patch = <String, Object?>{
          'status': OrderStatus.collected.name,
          'collectedAt': FieldValue.serverTimestamp(),
          'enteredPickupCode': code,
        };
        if (receiveCash) patch['paymentStatus'] = PaymentStatus.cashReceived.wire;
        tx.update(orderRef, patch);
        if (ticketSnap.exists) {
          tx.update(ticketRef, {'status': OrderStatus.collected.name});
        }
      });
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        throw OrderException(wrongPickupCodeMessage);
      }
      rethrow;
    }
  }

  Stream<Map<String, Object?>?> watchPaymentProof(String orderGroupId) {
    return _db.collection('paymentProofs').doc(orderGroupId).snapshots().map((doc) {
      final data = doc.data();
      if (data == null) return null;
      return asStringMap(data);
    });
  }

  Future<void> decidePayment({
    required String orderId,
    required PaymentStatus next,
    String rejectReason = '',
  }) async {
    final orderRef = _db.collection('orders').doc(orderId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(orderRef);
      final raw = snap.data();
      if (!snap.exists || raw == null) {
        throw OrderException('That order could not be found.');
      }
      final current = PaymentStatus.parse(readString(asStringMap(raw), 'paymentStatus'));
      if (current == null || staffPaymentDecision(from: current, to: next) == null) {
        throw OrderException('This payment can no longer be changed.');
      }
      if (next == PaymentStatus.rejected && rejectReason.trim().isEmpty) {
        throw OrderException('Add a reason for the rejection.');
      }
      tx.update(orderRef, {
        'paymentStatus': next.wire,
        'paymentRejectReason': next == PaymentStatus.rejected ? rejectReason.trim() : '',
      });
    });
  }

  Future<void> updateStatus(
    String orderId,
    OrderStatus next, {
    OrderStatus? onlyFrom,
    String? refundNote,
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
      if (refundNote != null) patch['refundNote'] = refundNote;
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

class _CheckoutSlot {
  _CheckoutSlot({
    required this.group,
    required this.counterRef,
    required this.restaurantRef,
    required this.cafeRef,
    required this.orderRef,
    required this.menuRefs,
  });

  final CartGroup group;
  final DocumentReference<Map<String, dynamic>> counterRef;
  final DocumentReference<Map<String, dynamic>> restaurantRef;
  final DocumentReference<Map<String, dynamic>> cafeRef;
  final DocumentReference<Map<String, dynamic>> orderRef;
  final List<DocumentReference<Map<String, dynamic>>> menuRefs;

  DocumentSnapshot<Map<String, dynamic>>? counterSnap;
  DocumentSnapshot<Map<String, dynamic>>? restaurantSnap;
  DocumentSnapshot<Map<String, dynamic>>? cafeSnap;
  List<DocumentSnapshot<Map<String, dynamic>>> menuSnaps = const [];
}
