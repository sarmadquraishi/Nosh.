import '../core/utils/cart_math.dart';
import '../core/utils/map_readers.dart';

class OrderLine {
  const OrderLine({
    required this.menuItemId,
    required this.name,
    required this.unitPrice,
    required this.quantity,
    required this.isVeg,
  });

  final String menuItemId;
  final String name;
  final int unitPrice;
  final int quantity;
  final bool isVeg;

  int get lineTotalAmount => lineTotal(price: unitPrice, quantity: quantity);

  static OrderLine? fromMap(Map<String, Object?> data) {
    final name = readString(data, 'name');
    final menuItemId = readString(data, 'menuItemId');
    if (name.isEmpty || menuItemId.isEmpty) return null;
    return OrderLine(
      menuItemId: menuItemId,
      name: name,
      unitPrice: readInt(data, 'unitPrice'),
      quantity: readInt(data, 'quantity', fallback: 1),
      isVeg: readBool(data, 'isVeg'),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'menuItemId': menuItemId,
      'name': name,
      'unitPrice': unitPrice,
      'quantity': quantity,
      'isVeg': isVeg,
    };
  }
}

List<OrderLine> readOrderLines(Object? raw) {
  if (raw is! List) return const [];
  final lines = <OrderLine>[];
  for (final entry in raw) {
    final line = OrderLine.fromMap(asStringMap(entry));
    if (line != null) lines.add(line);
  }
  return lines;
}
