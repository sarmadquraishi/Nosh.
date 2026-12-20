import '../../models/cafe_order.dart';

class OrderHistoryEntry {
  const OrderHistoryEntry({required this.order, required this.placedTogether});

  final CafeOrder order;

  /// True when another order in the list shares this order's group id.
  final bool placedTogether;
}

/// Newest first. Orders that share an [CafeOrder.orderGroupId] stay adjacent
/// and are never combined into one row.
List<OrderHistoryEntry> buildOrderHistory(List<CafeOrder> orders) {
  final sorted = [...orders]..sort((a, b) => compareOrders(a, b, newestFirst: true));
  final keys = <String>[];
  final buckets = <String, List<CafeOrder>>{};
  for (final order in sorted) {
    final key = order.orderGroupId.isEmpty ? 'order:${order.id}' : 'group:${order.orderGroupId}';
    if (!buckets.containsKey(key)) keys.add(key);
    (buckets[key] ??= []).add(order);
  }
  final rows = <OrderHistoryEntry>[];
  for (final key in keys) {
    final members = buckets[key]!;
    final together = members.length > 1;
    for (final order in members) {
      rows.add(OrderHistoryEntry(order: order, placedTogether: together));
    }
  }
  return rows;
}
