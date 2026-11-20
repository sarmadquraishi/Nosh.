import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/map_readers.dart';
import 'order_line.dart';
import 'order_status.dart';

class CafeOrder {
  const CafeOrder({
    required this.id,
    required this.userId,
    required this.cafeteriaId,
    required this.cafeteriaName,
    required this.items,
    required this.total,
    required this.status,
    required this.tokenNo,
    required this.counterId,
    required this.createdAt,
    required this.notes,
    this.pickupTime,
    this.preparingAt,
    this.readyAt,
    this.collectedAt,
  });

  final String id;
  final String userId;
  final String cafeteriaId;
  final String cafeteriaName;
  final List<OrderLine> items;
  final int total;
  final OrderStatus status;
  final int tokenNo;
  final String counterId;
  final DateTime createdAt;
  final String notes;
  final DateTime? pickupTime;
  final DateTime? preparingAt;
  final DateTime? readyAt;
  final DateTime? collectedAt;

  static CafeOrder? fromMap(String id, Map<String, Object?> data) {
    final status = OrderStatus.parse(readString(data, 'status'));
    final userId = readString(data, 'userId');
    if (status == null || userId.isEmpty) return null;
    return CafeOrder(
      id: id,
      userId: userId,
      cafeteriaId: readString(data, 'cafeteriaId'),
      cafeteriaName: readString(data, 'cafeteriaName'),
      items: readOrderLines(data['items']),
      total: readInt(data, 'total'),
      status: status,
      tokenNo: readInt(data, 'tokenNo'),
      counterId: readString(data, 'counterId'),
      createdAt: _timestamp(data['createdAt']) ?? DateTime.now(),
      notes: readString(data, 'notes'),
      pickupTime: _timestamp(data['pickupTime']),
      preparingAt: _timestamp(data['preparingAt']),
      readyAt: _timestamp(data['readyAt']),
      collectedAt: _timestamp(data['collectedAt']),
    );
  }
}

DateTime? _timestamp(Object? value) {
  if (value is Timestamp) return value.toDate();
  return readDate(value);
}
