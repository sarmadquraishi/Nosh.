enum OrderStatus {
  pending,
  preparing,
  ready,
  collected,
  cancelled;

  static OrderStatus? parse(String? value) {
    for (final status in OrderStatus.values) {
      if (status.name == value) return status;
    }
    return null;
  }

  String get label => switch (this) {
        OrderStatus.pending => 'Pending',
        OrderStatus.preparing => 'Preparing',
        OrderStatus.ready => 'Ready',
        OrderStatus.collected => 'Collected',
        OrderStatus.cancelled => 'Cancelled',
      };

  bool get isActive =>
      this == OrderStatus.pending || this == OrderStatus.preparing;

  int get stepIndex => switch (this) {
        OrderStatus.pending => 0,
        OrderStatus.preparing => 1,
        OrderStatus.ready => 2,
        OrderStatus.collected => 3,
        OrderStatus.cancelled => 0,
      };
}
