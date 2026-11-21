import '../../models/order_status.dart';
import '../../models/order_ticket.dart';

int estimateWaitMinutes({
  required int activeOrders,
  required int avgPrepMinutes,
}) {
  final active = activeOrders < 0 ? 0 : activeOrders;
  final prep = avgPrepMinutes <= 0 ? 3 : avgPrepMinutes;
  return active * prep;
}

/// Pending and preparing tickets. Scheduled filtering is added in Phase 9.2.
int countBusyTickets(Iterable<OrderTicket> tickets) {
  var count = 0;
  for (final ticket in tickets) {
    if (ticket.status == OrderStatus.pending || ticket.status == OrderStatus.preparing) {
      count++;
    }
  }
  return count;
}
