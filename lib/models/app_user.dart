import 'package:cloud_firestore/cloud_firestore.dart';

import 'user_role.dart';

/// Profile stored at `users/{uid}`.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.regNo,
    required this.email,
    required this.role,
    required this.createdAt,
    this.cafeteriaId,
    this.restaurantId,
    this.fcmToken,
  });

  final String id;
  final String name;
  final String regNo;
  final String email;
  final UserRole role;
  final String? cafeteriaId;

  /// Set for kitchen and owner accounts. Scopes the portal to one restaurant.
  final String? restaurantId;
  final String? fcmToken;
  final DateTime createdAt;

  String get firstName {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'there';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  static AppUser? fromMap(String id, Map<String, Object?> data) {
    final role = UserRole.parse(_string(data, 'role'));
    if (role == null) return null;
    return AppUser(
      id: id,
      name: _string(data, 'name'),
      regNo: _string(data, 'regNo'),
      email: _string(data, 'email'),
      role: role,
      cafeteriaId: _optionalString(data, 'cafeteriaId'),
      restaurantId: _optionalString(data, 'restaurantId'),
      fcmToken: _optionalString(data, 'fcmToken'),
      createdAt: _date(data['createdAt']),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'name': name,
      'regNo': regNo,
      'email': email,
      'role': role.name,
      'cafeteriaId': cafeteriaId,
      'restaurantId': restaurantId,
      'fcmToken': fcmToken,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  AppUser copyWith({
    String? name,
    String? regNo,
    String? email,
    UserRole? role,
    String? cafeteriaId,
    String? restaurantId,
    String? fcmToken,
    DateTime? createdAt,
    bool clearCafeteriaId = false,
    bool clearRestaurantId = false,
    bool clearFcmToken = false,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      regNo: regNo ?? this.regNo,
      email: email ?? this.email,
      role: role ?? this.role,
      cafeteriaId: clearCafeteriaId ? null : (cafeteriaId ?? this.cafeteriaId),
      restaurantId: clearRestaurantId ? null : (restaurantId ?? this.restaurantId),
      fcmToken: clearFcmToken ? null : (fcmToken ?? this.fcmToken),
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

String _string(Map<String, Object?> data, String key) {
  final value = data[key];
  return value is String ? value : '';
}

String? _optionalString(Map<String, Object?> data, String key) {
  final value = data[key];
  if (value is String && value.isNotEmpty) return value;
  return null;
}

DateTime _date(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return DateTime.now();
}
