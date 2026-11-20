enum BusyLevel { quiet, steady, busy }

BusyLevel busyLevelFor(int activeOrders) {
  if (activeOrders <= 3) return BusyLevel.quiet;
  if (activeOrders <= 8) return BusyLevel.steady;
  return BusyLevel.busy;
}

String busyLabel(BusyLevel level) => switch (level) {
      BusyLevel.quiet => 'Quiet',
      BusyLevel.steady => 'Steady',
      BusyLevel.busy => 'Busy',
    };
