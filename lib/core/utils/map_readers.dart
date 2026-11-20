Map<String, Object?> asStringMap(Object? raw) {
  if (raw is! Map) return const {};
  final data = <String, Object?>{};
  for (final entry in raw.entries) {
    final key = entry.key;
    if (key is String) data[key] = entry.value as Object?;
  }
  return data;
}

String readString(Map<String, Object?> data, String key, {String fallback = ''}) {
  final value = data[key];
  return value is String ? value : fallback;
}

String? readOptionalString(Map<String, Object?> data, String key) {
  final value = data[key];
  if (value is String && value.isNotEmpty) return value;
  return null;
}

int readInt(Map<String, Object?> data, String key, {int fallback = 0}) {
  final value = data[key];
  if (value is int) return value;
  if (value is num) return value.round();
  return fallback;
}

bool readBool(Map<String, Object?> data, String key, {bool fallback = false}) {
  final value = data[key];
  return value is bool ? value : fallback;
}

DateTime? readDate(Object? value) {
  if (value is DateTime) return value;
  return null;
}
