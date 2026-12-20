import '../../models/cafe_order.dart';
import '../../models/order_status.dart';
import '../../models/payment.dart';

const unpaidOnlineLimit = Duration(minutes: 10);

const successTestCard = '4242424242424242';
const declinedTestCard = '4000000000000002';
const successTestPhone = '03001234567';
const declinedTestPhone = '03000000000';

class GatewayInput {
  const GatewayInput({
    required this.channel,
    required this.now,
    this.cardNumber = '',
    this.expiry = '',
    this.cvv = '',
    this.holder = '',
    this.phone = '',
  });

  final OnlineChannel channel;
  final DateTime now;
  final String cardNumber;
  final String expiry;
  final String cvv;
  final String holder;
  final String phone;
}

class GatewayDecision {
  const GatewayDecision._({required this.accepted, this.message, this.paymentRef});

  const GatewayDecision.accepted(String ref) : this._(accepted: true, paymentRef: ref);

  const GatewayDecision.rejected(String message) : this._(accepted: false, message: message);

  final bool accepted;
  final String? message;
  final String? paymentRef;
}

String _digits(String value) => value.replaceAll(RegExp(r'\D'), '');

GatewayDecision simulateGateway(GatewayInput input) {
  return switch (input.channel) {
    OnlineChannel.card => _card(input),
    OnlineChannel.jazzCash || OnlineChannel.easyPaisa => _wallet(input),
  };
}

GatewayDecision _card(GatewayInput input) {
  final number = _digits(input.cardNumber);
  if (number.length != 16) {
    return const GatewayDecision.rejected('Enter a 16-digit card number.');
  }
  final expiry = _expiry(input.expiry, input.now);
  if (expiry != null) return GatewayDecision.rejected(expiry);
  if (!RegExp(r'^\d{3}$').hasMatch(input.cvv.trim())) {
    return const GatewayDecision.rejected('Enter a 3-digit CVV.');
  }
  if (input.holder.trim().length < 2) {
    return const GatewayDecision.rejected('Enter the name on the card.');
  }
  if (number == successTestCard) {
    return GatewayDecision.accepted('sim_card_${input.now.millisecondsSinceEpoch}');
  }
  if (number == declinedTestCard) {
    return const GatewayDecision.rejected('The bank declined this card.');
  }
  return const GatewayDecision.rejected(
    'Use test card $successTestCard to succeed, or $declinedTestCard to decline.',
  );
}

String? _expiry(String raw, DateTime now) {
  final match = RegExp(r'^(0[1-9]|1[0-2])\/(\d{2})$').firstMatch(raw.trim());
  if (match == null) return 'Enter an expiry as MM/YY.';
  final month = int.parse(match.group(1)!);
  final year = 2000 + int.parse(match.group(2)!);
  final end = DateTime(year, month + 1);
  if (!end.isAfter(now)) return 'This card has expired.';
  return null;
}

GatewayDecision _wallet(GatewayInput input) {
  final phone = _digits(input.phone);
  if (!RegExp(r'^03\d{9}$').hasMatch(phone)) {
    return const GatewayDecision.rejected('Enter a mobile number like 03001234567.');
  }
  if (phone == successTestPhone) {
    final prefix = input.channel == OnlineChannel.jazzCash ? 'jazz' : 'easy';
    return GatewayDecision.accepted('sim_${prefix}_${input.now.millisecondsSinceEpoch}');
  }
  if (phone == declinedTestPhone) {
    return const GatewayDecision.rejected('The wallet declined this payment.');
  }
  return const GatewayDecision.rejected(
    'Use $successTestPhone to succeed, or $declinedTestPhone to decline.',
  );
}

bool kitchenMayPrepare(CafeOrder order) {
  if (order.paymentMethod == PaymentMethod.counter) {
    return order.paymentStatus == PaymentStatus.cashDue ||
        order.paymentStatus == PaymentStatus.cashReceived;
  }
  return order.paymentStatus == PaymentStatus.verified;
}

bool hiddenFromKitchen(CafeOrder order) {
  if (order.paymentMethod != PaymentMethod.online) return false;
  return order.paymentStatus == PaymentStatus.unpaid ||
      order.paymentStatus == PaymentStatus.rejected;
}

bool shouldExpireUnpaidOnline(CafeOrder order, DateTime now) {
  if (order.paymentMethod != PaymentMethod.online) return false;
  if (order.paymentStatus != PaymentStatus.unpaid) return false;
  if (order.status != OrderStatus.pending) return false;
  if (order.createdAtIsPending) return false;
  return !now.isBefore(order.createdAt.add(unpaidOnlineLimit));
}

bool canStudentCancel(CafeOrder order) {
  return order.status == OrderStatus.pending;
}

/// Verified online cancellations leave a simulated refund note.
String? refundNoteForCancel(CafeOrder order) {
  if (order.paymentMethod == PaymentMethod.online &&
      order.paymentStatus == PaymentStatus.verified) {
    return 'refund pending';
  }
  return null;
}

bool countsAsRevenue(CafeOrder order) {
  if (order.status == OrderStatus.cancelled) return false;
  return order.paymentStatus == PaymentStatus.verified ||
      order.paymentStatus == PaymentStatus.cashReceived;
}

int paidRevenue(Iterable<CafeOrder> orders) {
  var total = 0;
  for (final order in orders) {
    if (countsAsRevenue(order)) total += order.total;
  }
  return total;
}

bool canSubmitProof(PaymentStatus status) {
  return status == PaymentStatus.unpaid || status == PaymentStatus.rejected;
}

PaymentStatus? staffPaymentDecision({
  required PaymentStatus from,
  required PaymentStatus to,
}) {
  final allowed = from == PaymentStatus.awaitingVerification &&
      (to == PaymentStatus.verified || to == PaymentStatus.rejected);
  final cash = from == PaymentStatus.cashDue && to == PaymentStatus.cashReceived;
  if (allowed || cash) return to;
  return null;
}
