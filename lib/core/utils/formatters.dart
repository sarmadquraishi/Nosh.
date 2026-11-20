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

String greetingFor(DateTime now) {
  if (now.hour < 12) return 'Good morning';
  if (now.hour < 17) return 'Good afternoon';
  return 'Good evening';
}
