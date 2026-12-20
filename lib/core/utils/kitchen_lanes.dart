import '../../models/cafe_order.dart';
import '../../models/order_status.dart';
import 'order_codes.dart';

enum KitchenColumn { upcoming, fresh, preparing, ready }

/// Live Orders page. Far-ahead pickups stay on the Scheduled page.
const kitchenColumns = <KitchenColumn>[
  KitchenColumn.fresh,
  KitchenColumn.preparing,
  KitchenColumn.ready,
];

const promotionLead = Duration(minutes: 10);

String kitchenColumnLabel(KitchenColumn column) {
  return switch (column) {
    KitchenColumn.upcoming => 'Upcoming',
    KitchenColumn.fresh => 'New',
    KitchenColumn.preparing => 'Preparing',
    KitchenColumn.ready => 'Ready',
  };
}

bool isCompletedToday(CafeOrder order, DateTime now) {
  if (order.status != OrderStatus.collected && order.status != OrderStatus.cancelled) {
    return false;
  }
  final stamp = order.status == OrderStatus.collected
      ? (order.collectedAt ?? order.createdAt)
      : order.createdAt;
  if (order.createdAtIsPending) return true;
  return stamp.year == now.year && stamp.month == now.month && stamp.day == now.day;
}

bool isScheduledAhead(CafeOrder order, DateTime now) {
  final pickup = order.pickupTime;
  if (order.status != OrderStatus.pending || pickup == null) return false;
  return pickup.isAfter(now.add(promotionLead));
}

/// Pending tickets whose pickup is inside the lead window, including the boundary.
bool isPromotedScheduled(CafeOrder order, DateTime now) {
  final pickup = order.pickupTime;
  if (order.status != OrderStatus.pending || pickup == null) return false;
  return !isScheduledAhead(order, now);
}

Duration timeUntilPromotion(DateTime pickup, DateTime now) {
  final left = pickup.subtract(promotionLead).difference(now);
  return left.isNegative ? Duration.zero : left;
}

/// Whole minutes, rounded up, so the row still says "in 1m" during the last minute.
String movesToNewLabel(Duration until) {
  if (until <= Duration.zero) return 'moves to New in 0m';
  final minutes = (until.inSeconds + 59) ~/ 60;
  if (minutes >= 60) {
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    if (rest == 0) return 'moves to New in ${hours}h';
    return 'moves to New in ${hours}h ${rest}m';
  }
  return 'moves to New in ${minutes}m';
}

class PickupHourGroup {
  const PickupHourGroup({required this.hourStart, required this.orders});

  final DateTime hourStart;
  final List<CafeOrder> orders;
}

List<CafeOrder> scheduledAheadOrders(List<CafeOrder> orders, DateTime now) {
  final lane = <CafeOrder>[
    for (final order in orders)
      if (isScheduledAhead(order, now)) order,
  ];
  lane.sort((a, b) => a.pickupTime!.compareTo(b.pickupTime!));
  return lane;
}

List<PickupHourGroup> groupScheduledByHour(List<CafeOrder> scheduled) {
  final grouped = <DateTime, List<CafeOrder>>{};
  for (final order in scheduled) {
    final pickup = order.pickupTime;
    if (pickup == null) continue;
    final start = DateTime(pickup.year, pickup.month, pickup.day, pickup.hour);
    grouped.putIfAbsent(start, () => <CafeOrder>[]).add(order);
  }
  final keys = grouped.keys.toList()..sort();
  return [
    for (final key in keys)
      PickupHourGroup(hourStart: key, orders: List<CafeOrder>.unmodifiable(grouped[key]!)),
  ];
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
  if (column == KitchenColumn.fresh) return _newLane(orders, now);
  final lane = <CafeOrder>[
    for (final order in orders)
      if (columnFor(order, now) == column) order,
  ];
  lane.sort((a, b) => compareOrders(a, b, newestFirst: false));
  return lane;
}

/// Scheduled tickets that were on the Scheduled page last time and are now due.
List<CafeOrder> newlyPromotedOrders({
  required Set<String> previouslyScheduledIds,
  required List<CafeOrder> orders,
  required DateTime now,
}) {
  final due = <CafeOrder>[
    for (final order in orders)
      if (previouslyScheduledIds.contains(order.id) && isPromotedScheduled(order, now)) order,
  ];
  due.sort((a, b) => a.pickupTime!.compareTo(b.pickupTime!));
  return due;
}

String scheduledDueBanner(int tokenNo) {
  return 'Scheduled order ${formatToken(tokenNo)} is due in 10 min';
}

class KitchenSummary {
  const KitchenSummary({
    required this.inQueue,
    required this.averageWait,
    required this.completedToday,
  });

  final int inQueue;

  /// Mean time from createdAt to collectedAt for tickets collected today.
  /// Null when none of today's collections have both timestamps.
  final Duration? averageWait;
  final int completedToday;
}

KitchenSummary kitchenSummary(List<CafeOrder> orders, DateTime now) {
  final queue = <CafeOrder>[
    for (final order in orders)
      if (columnFor(order, now) case final column?)
        if (column != KitchenColumn.upcoming) order,
  ];
  var seconds = 0;
  var collected = 0;
  for (final order in orders) {
    if (!isCompletedToday(order, now) || order.status != OrderStatus.collected) continue;
    final doneAt = order.collectedAt;
    if (doneAt == null || order.createdAtIsPending) continue;
    final age = doneAt.difference(order.createdAt);
    if (age.isNegative) continue;
    seconds += age.inSeconds;
    collected++;
  }
  final average = collected == 0 ? null : Duration(seconds: seconds ~/ collected);
  var completed = 0;
  for (final order in orders) {
    if (isCompletedToday(order, now)) completed++;
  }
  return KitchenSummary(
    inQueue: queue.length,
    averageWait: average,
    completedToday: completed,
  );
}

List<CafeOrder> _newLane(List<CafeOrder> orders, DateTime now) {
  final promoted = <CafeOrder>[];
  final walkIn = <CafeOrder>[];
  for (final order in orders) {
    if (columnFor(order, now) != KitchenColumn.fresh) continue;
    if (isPromotedScheduled(order, now)) {
      promoted.add(order);
    } else {
      walkIn.add(order);
    }
  }
  promoted.sort((a, b) {
    final byPickup = a.pickupTime!.compareTo(b.pickupTime!);
    if (byPickup != 0) return byPickup;
    return compareOrders(a, b, newestFirst: false);
  });
  walkIn.sort((a, b) => compareOrders(a, b, newestFirst: false));
  return [...promoted, ...walkIn];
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
