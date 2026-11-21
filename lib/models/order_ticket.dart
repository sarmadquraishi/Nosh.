import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/map_readers.dart';
import 'order_status.dart';

/// Public busy-signal mirror of an order. No names, prices, or user id.
class OrderTicket {
  const OrderTicket({
    required this.id,
    required this.cafeteriaId,
    required this.restaurantId,
    required this.status,
    this.pickupTime,
  });

  final String id;
  final String cafeteriaId;
  final String restaurantId;
  final OrderStatus status;
  final DateTime? pickupTime;

  static OrderTicket? fromMap(String id, Map<String, Object?> data) {
    final status = OrderStatus.parse(readString(data, 'status'));
    final cafeteriaId = readString(data, 'cafeteriaId');
    final restaurantId = readString(data, 'restaurantId');
    if (status == null || cafeteriaId.isEmpty || restaurantId.isEmpty) return null;
    return OrderTicket(
      id: id,
      cafeteriaId: cafeteriaId,
      restaurantId: restaurantId,
      status: status,
      pickupTime: _timestamp(data['pickupTime']),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'cafeteriaId': cafeteriaId,
      'restaurantId': restaurantId,
      'status': status.name,
      'pickupTime': pickupTime == null ? null : Timestamp.fromDate(pickupTime!),
    };
  }

  OrderTicket copyWith({OrderStatus? status}) {
    return OrderTicket(
      id: id,
      cafeteriaId: cafeteriaId,
      restaurantId: restaurantId,
      status: status ?? this.status,
      pickupTime: pickupTime,
    );
  }
}

DateTime? _timestamp(Object? value) {
  if (value is Timestamp) return value.toDate();
  return readDate(value);
}
