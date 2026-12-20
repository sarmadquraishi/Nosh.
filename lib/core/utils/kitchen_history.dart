import '../../models/cafe_order.dart';
import '../../models/order_status.dart';
import 'order_codes.dart';

enum HistoryWindow { today, yesterday, last7Days }

String historyWindowLabel(HistoryWindow window) {
  return switch (window) {
    HistoryWindow.today => 'Today',
    HistoryWindow.yesterday => 'Yesterday',
    HistoryWindow.last7Days => 'Last 7 days',
  };
}

bool isClosedOrder(CafeOrder order) {
  return order.status == OrderStatus.collected || order.status == OrderStatus.cancelled;
}

/// Collected tickets use the collection time. Cancelled tickets use the order time.
DateTime historyStamp(CafeOrder order) {
  if (order.status == OrderStatus.collected) {
    return order.collectedAt ?? order.createdAt;
  }
  return order.createdAt;
}

bool tokenMatches(CafeOrder order, String query) {
  final trimmed = query.trim();
  if (trimmed.isEmpty) return true;
  return formatToken(order.tokenNo).contains(trimmed) || order.tokenNo.toString().contains(trimmed);
}

bool inHistoryWindow(DateTime stamp, HistoryWindow window, DateTime now) {
  final day = DateTime(stamp.year, stamp.month, stamp.day);
  final today = DateTime(now.year, now.month, now.day);
  return switch (window) {
    HistoryWindow.today => day == today,
    HistoryWindow.yesterday => day == today.subtract(const Duration(days: 1)),
    HistoryWindow.last7Days =>
      !day.isBefore(today.subtract(const Duration(days: 6))) && !day.isAfter(today),
  };
}

List<CafeOrder> filterHistory({
  required List<CafeOrder> orders,
  required HistoryWindow window,
  required DateTime now,
  String tokenQuery = '',
}) {
  final matches = <CafeOrder>[
    for (final order in orders)
      if (isClosedOrder(order) &&
          inHistoryWindow(historyStamp(order), window, now) &&
          tokenMatches(order, tokenQuery))
        order,
  ];
  matches.sort((a, b) => historyStamp(b).compareTo(historyStamp(a)));
  return matches;
}
