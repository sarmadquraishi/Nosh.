int estimateWaitMinutes({
  required int activeOrders,
  required int avgPrepMinutes,
}) {
  final active = activeOrders < 0 ? 0 : activeOrders;
  final prep = avgPrepMinutes <= 0 ? 3 : avgPrepMinutes;
  return active * prep;
}
