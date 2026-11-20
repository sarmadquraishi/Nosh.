import '../../models/cafeteria.dart';

/// Returns a message when [pickup] is not allowed, or null when it is.
String? pickupProblem({
  required DateTime pickup,
  required DateTime now,
  required Cafeteria cafeteria,
}) {
  if (!cafeteria.isOpen) return 'This cafeteria is closed.';
  if (pickup.isBefore(now.add(const Duration(minutes: 10)))) {
    return 'Choose a time at least 10 minutes from now.';
  }
  final sameDay = pickup.year == now.year &&
      pickup.month == now.month &&
      pickup.day == now.day;
  if (!sameDay) return 'Pickup has to be later today.';
  final minutes = pickup.hour * 60 + pickup.minute;
  if (minutes < cafeteria.openMinutes || minutes >= cafeteria.closeMinutes) {
    return 'That time is outside cafeteria hours.';
  }
  return null;
}
