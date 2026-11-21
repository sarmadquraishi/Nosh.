import '../core/utils/map_readers.dart';

/// A stall inside a cafeteria. Menus, orders, and staff hang off this id.
class Restaurant {
  const Restaurant({
    required this.id,
    required this.cafeteriaId,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.isOpen,
    required this.openMinutes,
    required this.closeMinutes,
    required this.avgPrepMinutes,
    required this.ownerId,
  });

  final String id;
  final String cafeteriaId;
  final String name;
  final String description;
  final String imageUrl;
  final bool isOpen;
  final int openMinutes;
  final int closeMinutes;
  final int avgPrepMinutes;

  /// Auth uid of the owner, or empty when the campus admin has not assigned one.
  final String ownerId;

  static Restaurant? fromMap(String id, Map<String, Object?> data) {
    final name = readString(data, 'name');
    final cafeteriaId = readString(data, 'cafeteriaId');
    if (name.isEmpty || cafeteriaId.isEmpty) return null;
    return Restaurant(
      id: id,
      cafeteriaId: cafeteriaId,
      name: name,
      description: readString(data, 'description'),
      imageUrl: readString(data, 'imageUrl'),
      isOpen: readBool(data, 'isOpen', fallback: true),
      openMinutes: readInt(data, 'openMinutes', fallback: 8 * 60),
      closeMinutes: readInt(data, 'closeMinutes', fallback: 21 * 60),
      avgPrepMinutes: readInt(data, 'avgPrepMinutes', fallback: 3),
      ownerId: readString(data, 'ownerId'),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'cafeteriaId': cafeteriaId,
      'name': name,
      'description': description,
      'imageUrl': imageUrl,
      'isOpen': isOpen,
      'openMinutes': openMinutes,
      'closeMinutes': closeMinutes,
      'avgPrepMinutes': avgPrepMinutes,
      'ownerId': ownerId,
    };
  }

  Restaurant copyWith({
    String? cafeteriaId,
    String? name,
    String? description,
    String? imageUrl,
    bool? isOpen,
    int? openMinutes,
    int? closeMinutes,
    int? avgPrepMinutes,
    String? ownerId,
  }) {
    return Restaurant(
      id: id,
      cafeteriaId: cafeteriaId ?? this.cafeteriaId,
      name: name ?? this.name,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      isOpen: isOpen ?? this.isOpen,
      openMinutes: openMinutes ?? this.openMinutes,
      closeMinutes: closeMinutes ?? this.closeMinutes,
      avgPrepMinutes: avgPrepMinutes ?? this.avgPrepMinutes,
      ownerId: ownerId ?? this.ownerId,
    );
  }
}
