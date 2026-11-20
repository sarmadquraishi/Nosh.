import 'package:intl/intl.dart';

String formatToken(int tokenNo) {
  final safe = tokenNo < 0 ? 0 : tokenNo;
  return safe.toString().padLeft(3, '0');
}

String dailyCounterId(String cafeteriaId, DateTime when) {
  return '${cafeteriaId}_${DateFormat('yyyyMMdd').format(when)}';
}
