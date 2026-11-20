import '../../models/cafe_order.dart';
import '../../models/order_status.dart';

enum ScanOutcome { ready, invalid, wrongCafeteria, alreadyCollected, notReady }

ScanOutcome classifyScan({
  required CafeOrder? order,
  required String cafeteriaId,
}) {
  if (order == null) return ScanOutcome.invalid;
  if (order.cafeteriaId != cafeteriaId) return ScanOutcome.wrongCafeteria;
  if (order.status == OrderStatus.collected) return ScanOutcome.alreadyCollected;
  if (order.status != OrderStatus.ready) return ScanOutcome.notReady;
  return ScanOutcome.ready;
}

String scanOutcomeMessage(ScanOutcome outcome) {
  return switch (outcome) {
    ScanOutcome.ready => 'Ticket confirmed.',
    ScanOutcome.invalid => 'This QR is not a CafeQ ticket.',
    ScanOutcome.wrongCafeteria => 'This ticket belongs to another cafeteria.',
    ScanOutcome.alreadyCollected => 'This ticket was already collected.',
    ScanOutcome.notReady => 'This order is not ready for pickup yet.',
  };
}
