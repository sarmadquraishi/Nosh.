import '../core/utils/map_readers.dart';

class Cafeteria {
  const Cafeteria({
    required this.id,
    required this.name,
    required this.location,
    required this.description,
    required this.imageUrl,
    required this.openMinutes,
    required this.closeMinutes,
    required this.avgPrepMinutes,
    required this.activeOrderCount,
    required this.isOpen,
  });

  final String id;
  final String name;
  final String location;
  final String description;
  final String imageUrl;
  final int openMinutes;
  final int closeMinutes;
  final int avgPrepMinutes;
  final int activeOrderCount;
  final bool isOpen;

  static Cafeteria? fromMap(String id, Map<String, Object?> data) {
    final name = readString(data, 'name');
    if (name.isEmpty) return null;
    return Cafeteria(
      id: id,
      name: name,
      location: readString(data, 'location'),
      description: readString(data, 'description'),
      imageUrl: readString(data, 'imageUrl'),
      openMinutes: readInt(data, 'openMinutes', fallback: 8 * 60),
      closeMinutes: readInt(data, 'closeMinutes', fallback: 21 * 60),
      avgPrepMinutes: readInt(data, 'avgPrepMinutes', fallback: 3),
      activeOrderCount: readInt(data, 'activeOrderCount'),
      isOpen: readBool(data, 'isOpen', fallback: true),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'name': name,
      'location': location,
      'description': description,
      'imageUrl': imageUrl,
      'openMinutes': openMinutes,
      'closeMinutes': closeMinutes,
      'avgPrepMinutes': avgPrepMinutes,
      'activeOrderCount': activeOrderCount,
      'isOpen': isOpen,
    };
  }

  Cafeteria copyWith({
    String? name,
    String? location,
    String? description,
    String? imageUrl,
    int? openMinutes,
    int? closeMinutes,
    int? avgPrepMinutes,
    int? activeOrderCount,
    bool? isOpen,
  }) {
    return Cafeteria(
      id: id,
      name: name ?? this.name,
      location: location ?? this.location,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      openMinutes: openMinutes ?? this.openMinutes,
      closeMinutes: closeMinutes ?? this.closeMinutes,
      avgPrepMinutes: avgPrepMinutes ?? this.avgPrepMinutes,
      activeOrderCount: activeOrderCount ?? this.activeOrderCount,
      isOpen: isOpen ?? this.isOpen,
    );
  }
}
