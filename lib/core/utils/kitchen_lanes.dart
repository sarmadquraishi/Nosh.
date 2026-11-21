import '../../models/cafe_order.dart';
import '../../models/order_status.dart';

enum KitchenColumn { upcoming, fresh, preparing, ready }

const kitchenColumns = <KitchenColumn>[
  KitchenColumn.upcoming,
  KitchenColumn.fresh,
  KitchenColumn.preparing,
  KitchenColumn.ready,
];

String kitchenColumnLabel(KitchenColumn column) {
  return switch (column) {
    KitchenColumn.upcoming => 'Upcoming',
    KitchenColumn.fresh => 'New',
    KitchenColumn.preparing => 'Preparing',
    KitchenColumn.ready => 'Ready',
  };
}

bool isScheduledAhead(CafeOrder order, DateTime now) {
  final pickup = order.pickupTime;
  if (order.status != OrderStatus.pending || pickup == null) return false;
  return pickup.isAfter(now.add(const Duration(minutes: 10)));
}

KitchenColumn? columnFor(CafeOrder order, DateTime now) {
  return switch (order.status) {
    OrderStatus.preparing => KitchenColumn.preparing,
    OrderStatus.ready => KitchenColumn.ready,
    OrderStatus.pending =>
      isScheduledAhead(order, now) ? KitchenColumn.upcoming : KitchenColumn.fresh,
    _ => null,
  };
}

List<CafeOrder> ordersInColumn(
  List<CafeOrder> orders,
  KitchenColumn column,
  DateTime now,
) {
  final lane = <CafeOrder>[
    for (final order in orders)
      if (columnFor(order, now) == column) order,
  ];
  lane.sort((a, b) => compareOrders(a, b, newestFirst: false));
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
