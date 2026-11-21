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

/// True when the kitchen should be working this ticket now.
///
/// Pending and preparing tickets count. A scheduled ticket counts only when
/// its pickup time is now or within the next 10 minutes.
bool countsTowardWait(OrderTicket ticket, DateTime now) {
  final active = ticket.status == OrderStatus.pending || ticket.status == OrderStatus.preparing;
  if (!active) return false;
  final pickup = ticket.pickupTime;
  if (pickup == null) return true;
  return !pickup.isAfter(now.add(const Duration(minutes: 10)));
}

int countBusyTickets(Iterable<OrderTicket> tickets, DateTime now) {
  var count = 0;
  for (final ticket in tickets) {
    if (countsTowardWait(ticket, now)) count++;
  }
  return count;
}
