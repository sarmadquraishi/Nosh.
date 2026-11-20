import '../core/utils/map_readers.dart';

class MenuItem {
  const MenuItem({
    required this.id,
    required this.cafeteriaId,
    required this.name,
    required this.description,
    required this.category,
    required this.price,
    required this.isVeg,
    required this.isAvailable,
    required this.imageUrl,
  });

  final String id;
  final String cafeteriaId;
  final String name;
  final String description;
  final String category;
  final int price;
  final bool isVeg;
  final bool isAvailable;
  final String imageUrl;

  static MenuItem? fromMap(String id, Map<String, Object?> data) {
    final name = readString(data, 'name');
    final cafeteriaId = readString(data, 'cafeteriaId');
    if (name.isEmpty || cafeteriaId.isEmpty) return null;
    return MenuItem(
      id: id,
      cafeteriaId: cafeteriaId,
      name: name,
      description: readString(data, 'description'),
      category: readString(data, 'category', fallback: 'Snacks'),
      price: readInt(data, 'price'),
      isVeg: readBool(data, 'isVeg'),
      isAvailable: readBool(data, 'isAvailable', fallback: true),
      imageUrl: readString(data, 'imageUrl'),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'cafeteriaId': cafeteriaId,
      'name': name,
      'description': description,
      'category': category,
      'price': price,
      'isVeg': isVeg,
      'isAvailable': isAvailable,
      'imageUrl': imageUrl,
    };
  }

  MenuItem copyWith({
    String? name,
    String? description,
    String? category,
    int? price,
    bool? isVeg,
    bool? isAvailable,
    String? imageUrl,
  }) {
    return MenuItem(
      id: id,
      cafeteriaId: cafeteriaId,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      price: price ?? this.price,
      isVeg: isVeg ?? this.isVeg,
      isAvailable: isAvailable ?? this.isAvailable,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }
}
