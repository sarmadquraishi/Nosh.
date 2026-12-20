import 'package:intl/intl.dart';

String formatRupees(int amount) {
  final formatted = NumberFormat.decimalPattern('en_PK').format(amount);
  return 'Rs $formatted';
}

String formatClockMinutes(int minutes) {
  final clamped = minutes.clamp(0, (23 * 60) + 59).toInt();
  final date = DateTime(2026, 1, 1, clamped ~/ 60, clamped % 60);
  return DateFormat.jm().format(date);
}

/// Hours and minutes for long waits. Under an hour, minutes and seconds.
String formatKitchenDuration(Duration duration) {
  final safe = duration.isNegative ? Duration.zero : duration;
  final hours = safe.inHours;
  final minutes = safe.inMinutes.remainder(60);
  final seconds = safe.inSeconds.remainder(60);
  if (hours > 0) {
    if (minutes == 0) return '${hours}h';
    return '${hours}h ${minutes}m';
  }
  if (minutes > 0) {
    if (seconds == 0) return '${minutes}m';
    return '${minutes}m ${seconds}s';
  }
  return '${seconds}s';
}

String greetingFor(DateTime now) {
  if (now.hour < 12) return 'Good morning';
  if (now.hour < 17) return 'Good afternoon';
  return 'Good evening';
}
