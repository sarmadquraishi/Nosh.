import '../core/utils/cart_math.dart';
import '../models/menu_item.dart';
import '../models/order_line.dart';

class CartLine {
  const CartLine({
    required this.item,
    required this.quantity,
    required this.restaurantId,
    required this.restaurantName,
    required this.cafeteriaId,
    required this.cafeteriaName,
  });

  final MenuItem item;
  final int quantity;
  final String restaurantId;
  final String restaurantName;
  final String cafeteriaId;
  final String cafeteriaName;

  int get lineTotalAmount => lineTotal(price: item.price, quantity: quantity);

  OrderLine toOrderLine() {
    return OrderLine(
      menuItemId: item.id,
      name: item.name,
      unitPrice: item.price,
      quantity: quantity,
      isVeg: item.isVeg,
    );
  }

  CartLine copyWith({int? quantity}) {
    return CartLine(
      item: item,
      quantity: quantity ?? this.quantity,
      restaurantId: restaurantId,
      restaurantName: restaurantName,
      cafeteriaId: cafeteriaId,
      cafeteriaName: cafeteriaName,
    );
  }
}

/// One restaurant's lines inside a mixed cart.
class CartGroup {
  const CartGroup({
    required this.restaurantId,
    required this.restaurantName,
    required this.cafeteriaId,
    required this.cafeteriaName,
    required this.lines,
  });

  final String restaurantId;
  final String restaurantName;
  final String cafeteriaId;
  final String cafeteriaName;
  final List<CartLine> lines;

  int get subtotal => cartTotal(
        lines.map((line) => (price: line.item.price, quantity: line.quantity)),
      );
}

/// Groups lines by restaurant, in the order the restaurants were added.
List<CartGroup> groupCartLines(List<CartLine> lines) {
  final order = <String>[];
  final buckets = <String, List<CartLine>>{};
  final names = <String, CartLine>{};
  for (final line in lines) {
    final bucket = buckets.putIfAbsent(line.restaurantId, () {
      order.add(line.restaurantId);
      return <CartLine>[];
    });
    bucket.add(line);
    names[line.restaurantId] = line;
  }
  return [
    for (final id in order)
      CartGroup(
        restaurantId: id,
        restaurantName: names[id]!.restaurantName,
        cafeteriaId: names[id]!.cafeteriaId,
        cafeteriaName: names[id]!.cafeteriaName,
        lines: List<CartLine>.unmodifiable(buckets[id]!),
      ),
  ];
}

class CartState {
  const CartState({
    this.lines = const [],
    this.notes = '',
  });

  final List<CartLine> lines;
  final String notes;

  bool get isEmpty => lines.isEmpty;

  List<CartGroup> get groups => groupCartLines(lines);

  int get itemCount {
    var count = 0;
    for (final line in lines) {
      count += line.quantity;
    }
    return count;
  }

  int get total => cartTotal(
        lines.map((line) => (price: line.item.price, quantity: line.quantity)),
      );

  int quantityOf(String itemId) {
    for (final line in lines) {
      if (line.item.id == itemId) return line.quantity;
    }
    return 0;
  }

  CartState copyWith({
    List<CartLine>? lines,
    String? notes,
  }) {
    return CartState(
      lines: lines ?? this.lines,
      notes: notes ?? this.notes,
    );
  }
}
