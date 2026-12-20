import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/map_readers.dart';
import 'order_line.dart';
import 'order_status.dart';
import 'payment.dart';

class CafeOrder {
  const CafeOrder({
    required this.id,
    required this.userId,
    required this.cafeteriaId,
    required this.cafeteriaName,
    required this.restaurantId,
    required this.restaurantName,
    required this.items,
    required this.total,
    required this.status,
    required this.tokenNo,
    required this.counterId,
    required this.orderGroupId,
    required this.createdAt,
    this.createdAtIsPending = false,
    required this.notes,
    this.pickupTime,
    this.preparingAt,
    this.readyAt,
    this.collectedAt,
    this.paymentMethod = PaymentMethod.counter,
    this.paymentStatus = PaymentStatus.cashReceived,
    this.paymentRef = '',
    this.paidAt,
    this.refundNote = '',
    this.paymentRejectReason = '',
  });

  final String id;
  final String userId;
  final String cafeteriaId;
  final String cafeteriaName;
  final String restaurantId;
  final String restaurantName;
  final List<OrderLine> items;
  final int total;
  final OrderStatus status;
  final int tokenNo;
  final String counterId;
  final String orderGroupId;
  final DateTime createdAt;

  /// True while Firestore has not resolved `createdAt` (a local pending write).
  final bool createdAtIsPending;
  final String notes;
  final DateTime? pickupTime;
  final DateTime? preparingAt;
  final DateTime? readyAt;
  final DateTime? collectedAt;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final String paymentRef;
  final DateTime? paidAt;
  final String refundNote;
  final String paymentRejectReason;

  static CafeOrder? fromMap(
    String id,
    Map<String, Object?> data, {
    bool createdAtIsPending = false,
  }) {
    final status = OrderStatus.parse(readString(data, 'status'));
    final userId = readString(data, 'userId');
    if (status == null || userId.isEmpty) return null;
    final createdAt = _timestamp(data['createdAt']);
    return CafeOrder(
      id: id,
      userId: userId,
      cafeteriaId: readString(data, 'cafeteriaId'),
      cafeteriaName: readString(data, 'cafeteriaName'),
      restaurantId: readString(data, 'restaurantId'),
      restaurantName: readString(data, 'restaurantName'),
      items: readOrderLines(data['items']),
      total: readInt(data, 'total'),
      status: status,
      tokenNo: readInt(data, 'tokenNo'),
      counterId: readString(data, 'counterId'),
      orderGroupId: readString(data, 'orderGroupId'),
      createdAt: createdAt ?? DateTime.fromMillisecondsSinceEpoch(0),
      createdAtIsPending: createdAtIsPending && createdAt == null,
      notes: readString(data, 'notes'),
      pickupTime: _timestamp(data['pickupTime']),
      preparingAt: _timestamp(data['preparingAt']),
      readyAt: _timestamp(data['readyAt']),
      collectedAt: _timestamp(data['collectedAt']),
      paymentMethod: PaymentMethod.parse(readString(data, 'paymentMethod')) ??
          PaymentMethod.counter,
      paymentStatus: PaymentStatus.parse(readString(data, 'paymentStatus')) ??
          PaymentStatus.cashReceived,
      paymentRef: readString(data, 'paymentRef'),
      paidAt: _timestamp(data['paidAt']),
      refundNote: readString(data, 'refundNote'),
      paymentRejectReason: readString(data, 'paymentRejectReason'),
    );
  }
}

/// Pending local writes sort as the newest orders until the server timestamp arrives.
int compareOrders(CafeOrder a, CafeOrder b, {required bool newestFirst}) {
  if (a.createdAtIsPending != b.createdAtIsPending) {
    if (newestFirst) return a.createdAtIsPending ? -1 : 1;
    return a.createdAtIsPending ? 1 : -1;
  }
  final byTime = a.createdAt.compareTo(b.createdAt);
  if (byTime != 0) return newestFirst ? -byTime : byTime;
  final byId = a.id.compareTo(b.id);
  return newestFirst ? -byId : byId;
}

DateTime orderInstant(CafeOrder order, DateTime now) {
  return order.createdAtIsPending ? now : order.createdAt;
}

DateTime? _timestamp(Object? value) {
  if (value is Timestamp) return value.toDate();
  return readDate(value);
}
