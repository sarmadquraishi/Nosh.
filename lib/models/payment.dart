enum PaymentMethod {
  online,
  counter;

  static PaymentMethod? parse(String? value) {
    return switch (value) {
      'online' => PaymentMethod.online,
      'counter' => PaymentMethod.counter,
      _ => null,
    };
  }

  String get label => switch (this) {
        PaymentMethod.online => 'Pay now',
        PaymentMethod.counter => 'Pay at counter',
      };
}

enum PaymentStatus {
  unpaid,
  awaitingVerification,
  verified,
  rejected,
  cashDue,
  cashReceived;

  static PaymentStatus? parse(String? value) {
    return switch (value) {
      'unpaid' => PaymentStatus.unpaid,
      'awaiting_verification' => PaymentStatus.awaitingVerification,
      'verified' => PaymentStatus.verified,
      'rejected' => PaymentStatus.rejected,
      'cash_due' => PaymentStatus.cashDue,
      'cash_received' => PaymentStatus.cashReceived,
      _ => null,
    };
  }

  String get wire => switch (this) {
        PaymentStatus.unpaid => 'unpaid',
        PaymentStatus.awaitingVerification => 'awaiting_verification',
        PaymentStatus.verified => 'verified',
        PaymentStatus.rejected => 'rejected',
        PaymentStatus.cashDue => 'cash_due',
        PaymentStatus.cashReceived => 'cash_received',
      };

  String get label => switch (this) {
        PaymentStatus.unpaid => 'Unpaid',
        PaymentStatus.awaitingVerification => 'Awaiting verification',
        PaymentStatus.verified => 'Verified',
        PaymentStatus.rejected => 'Rejected',
        PaymentStatus.cashDue => 'Cash due',
        PaymentStatus.cashReceived => 'Cash received',
      };
}

enum OnlineChannel { card, jazzCash, easyPaisa }

/// Status written when a checkout is created. Online stays unpaid until a
/// screenshot is attached. Counter orders are due at the stall.
PaymentStatus initialPaymentStatus(PaymentMethod method) {
  return switch (method) {
    PaymentMethod.online => PaymentStatus.unpaid,
    PaymentMethod.counter => PaymentStatus.cashDue,
  };
}
