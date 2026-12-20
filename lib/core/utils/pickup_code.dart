import 'dart:math';

import '../../models/cafe_order.dart';
import '../../models/order_status.dart';
import '../../models/payment.dart';

String newPickupCode(Random random) {
  return random.nextInt(10000).toString().padLeft(4, '0');
}

bool pickupCodeMatches(String entered, String secret) {
  return RegExp(r'^\d{4}$').hasMatch(entered) && entered == secret;
}

enum CollectBlock {
  wrongRestaurant,
  notReady,
  alreadyCollected,
  paymentNotVerified,
  cashNotReceived,
  locked,
}

String collectBlockMessage(CollectBlock block) {
  return switch (block) {
    CollectBlock.wrongRestaurant => 'This ticket belongs to another restaurant.',
    CollectBlock.notReady => 'This order is not ready for pickup yet.',
    CollectBlock.alreadyCollected => 'This ticket was already collected.',
    CollectBlock.paymentNotVerified => 'Payment is not verified yet.',
    CollectBlock.cashNotReceived => 'Confirm that the cash was received.',
    CollectBlock.locked => 'Too many wrong codes. Try again in a minute.',
  };
}

const wrongPickupCodeMessage = 'That code is not right.';

CollectBlock? collectBlock({
  required String staffRestaurantId,
  required CafeOrder order,
  required bool cashReceivedChecked,
  required bool locked,
}) {
  if (locked) return CollectBlock.locked;
  if (order.restaurantId != staffRestaurantId) return CollectBlock.wrongRestaurant;
  if (order.status == OrderStatus.collected) return CollectBlock.alreadyCollected;
  if (order.status != OrderStatus.ready) return CollectBlock.notReady;
  if (order.paymentMethod == PaymentMethod.online &&
      order.paymentStatus != PaymentStatus.verified) {
    return CollectBlock.paymentNotVerified;
  }
  if (order.paymentMethod == PaymentMethod.counter) {
    final received = order.paymentStatus == PaymentStatus.cashReceived ||
        (order.paymentStatus == PaymentStatus.cashDue && cashReceivedChecked);
    if (!received) return CollectBlock.cashNotReceived;
  }
  return null;
}

class PickupLockout {
  static const maxFailures = 5;
  static const lockFor = Duration(seconds: 60);

  final Map<String, ({int failures, DateTime? lockedUntil})> _attempts = {};

  bool isLocked(String orderId, DateTime now) {
    final until = _attempts[orderId]?.lockedUntil;
    return until != null && now.isBefore(until);
  }

  Duration? remaining(String orderId, DateTime now) {
    final until = _attempts[orderId]?.lockedUntil;
    if (until == null || !now.isBefore(until)) return null;
    return until.difference(now);
  }

  void recordWrong(String orderId, DateTime now) {
    final current = _attempts[orderId];
    var failures = current?.failures ?? 0;
    final until = current?.lockedUntil;
    if (until != null && !now.isBefore(until)) failures = 0;
    failures += 1;
    final lockedUntil = failures >= maxFailures ? now.add(lockFor) : null;
    _attempts[orderId] = (failures: lockedUntil == null ? failures : 0, lockedUntil: lockedUntil);
  }

  void reset(String orderId) {
    _attempts.remove(orderId);
  }
}
