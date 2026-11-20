import '../../models/cafe_order.dart';
import '../../models/order_status.dart';

List<CafeOrder> ordersInLane(List<CafeOrder> orders, OrderStatus status) {
  final lane = <CafeOrder>[
    for (final order in orders)
      if (order.status == status) order,
  ];
  lane.sort((a, b) => a.createdAt.compareTo(b.createdAt));
  return lane;
}

OrderStatus? nextKitchenStatus(OrderStatus status) {
  return switch (status) {
    OrderStatus.pending => OrderStatus.preparing,
    OrderStatus.preparing => OrderStatus.ready,
    OrderStatus.ready => OrderStatus.collected,
    _ => null,
  };
}

String kitchenActionLabel(OrderStatus status) {
  return switch (status) {
    OrderStatus.pending => 'Start preparing',
    OrderStatus.preparing => 'Mark ready',
    OrderStatus.ready => 'Mark collected',
    _ => 'Update',
  };
}
