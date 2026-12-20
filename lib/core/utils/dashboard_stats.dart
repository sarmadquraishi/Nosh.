import '../../models/cafe_order.dart';
import '../../models/order_status.dart';
import 'payment_flow.dart';

class SellerStat {
  const SellerStat({required this.name, required this.quantity});

  final String name;
  final int quantity;
}

class HourStat {
  const HourStat({required this.hour, required this.count});

  final int hour;
  final int count;
}

class DayStat {
  const DayStat({required this.day, required this.count});

  final DateTime day;
  final int count;
}

class DashboardStats {
  const DashboardStats({
    required this.ordersToday,
    required this.revenueToday,
    required this.averagePrepMinutes,
    required this.bestSellers,
    required this.peakHours,
    required this.daily,
  });

  final int ordersToday;
  final int revenueToday;
  final double? averagePrepMinutes;
  final List<SellerStat> bestSellers;
  final List<HourStat> peakHours;
  final List<DayStat> daily;
}

DashboardStats computeDashboardStats({
  required List<CafeOrder> orders,
  required DateTime now,
  required DateTime rangeStart,
  required DateTime rangeEnd,
  String? cafeteriaId,
  String? restaurantId,
}) {
  final scoped = <CafeOrder>[
    for (final order in orders)
      if (order.status != OrderStatus.cancelled &&
          (cafeteriaId == null || order.cafeteriaId == cafeteriaId) &&
          (restaurantId == null || order.restaurantId == restaurantId))
        order,
  ];
  final todayStart = DateTime(now.year, now.month, now.day);
  final todayEnd = todayStart.add(const Duration(days: 1));
  bool inWindow(CafeOrder order, DateTime start, DateTime end) {
    final at = orderInstant(order, now);
    return !at.isBefore(start) && at.isBefore(end);
  }

  final today = <CafeOrder>[
    for (final order in scoped)
      if (inWindow(order, todayStart, todayEnd)) order,
  ];
  final ranged = <CafeOrder>[
    for (final order in scoped)
      if (inWindow(order, rangeStart, rangeEnd)) order,
  ];

  var prepTotal = 0;
  var prepCount = 0;
  for (final order in ranged) {
    final readyAt = order.readyAt;
    if (readyAt == null || order.createdAtIsPending) continue;
    final minutes = readyAt.difference(order.createdAt).inMinutes;
    if (minutes < 0) continue;
    prepTotal += minutes;
    prepCount += 1;
  }

  final quantities = <String, int>{};
  for (final order in ranged) {
    for (final line in order.items) {
      quantities[line.name] = (quantities[line.name] ?? 0) + line.quantity;
    }
  }
  final sellers = [
    for (final entry in quantities.entries)
      SellerStat(name: entry.key, quantity: entry.value),
  ]..sort((a, b) => b.quantity.compareTo(a.quantity));

  final hours = List<int>.filled(24, 0);
  for (final order in ranged) {
    hours[orderInstant(order, now).hour] += 1;
  }

  final days = <DayStat>[];
  var cursor = DateTime(rangeStart.year, rangeStart.month, rangeStart.day);
  final last = DateTime(rangeEnd.year, rangeEnd.month, rangeEnd.day);
  while (cursor.isBefore(last) && days.length < 14) {
    final next = cursor.add(const Duration(days: 1));
    final count = ranged
        .where((order) => inWindow(order, cursor, next))
        .length;
    days.add(DayStat(day: cursor, count: count));
    cursor = next;
  }

  var revenue = 0;
  for (final order in today) {
    if (countsAsRevenue(order)) revenue += order.total;
  }

  return DashboardStats(
    ordersToday: today.length,
    revenueToday: revenue,
    averagePrepMinutes: prepCount == 0 ? null : prepTotal / prepCount,
    bestSellers: sellers.take(5).toList(),
    peakHours: [
      for (var hour = 8; hour <= 22; hour++) HourStat(hour: hour, count: hours[hour]),
    ],
    daily: days,
  );
}
