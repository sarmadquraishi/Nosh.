import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/map_readers.dart';
import 'order_status.dart';

/// Public busy-signal mirror of an order. No names, prices, or user id.
class OrderTicket {
  const OrderTicket({
    required this.id,
    required this.cafeteriaId,
    required this.status,
    this.pickupTime,
  });

  final String id;
  final String cafeteriaId;
  final OrderStatus status;
  final DateTime? pickupTime;

  static OrderTicket? fromMap(String id, Map<String, Object?> data) {
    final status = OrderStatus.parse(readString(data, 'status'));
    final cafeteriaId = readString(data, 'cafeteriaId');
    if (status == null || cafeteriaId.isEmpty) return null;
    return OrderTicket(
      id: id,
      cafeteriaId: cafeteriaId,
      status: status,
      pickupTime: _timestamp(data['pickupTime']),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'cafeteriaId': cafeteriaId,
      'status': status.name,
      'pickupTime': pickupTime == null ? null : Timestamp.fromDate(pickupTime!),
    };
  }

  OrderTicket copyWith({OrderStatus? status}) {
    return OrderTicket(
      id: id,
      cafeteriaId: cafeteriaId,
      status: status ?? this.status,
      pickupTime: pickupTime,
    );
  }
}

DateTime? _timestamp(Object? value) {
  if (value is Timestamp) return value.toDate();
  return readDate(value);
}
