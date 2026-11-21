import '../core/utils/cart_math.dart';
import '../models/menu_item.dart';
import '../models/order_line.dart';

class CartLine {
  const CartLine({required this.item, required this.quantity});

  final MenuItem item;
  final int quantity;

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
    return CartLine(item: item, quantity: quantity ?? this.quantity);
  }
}

class CartState {
  const CartState({
    this.cafeteriaId,
    this.cafeteriaName,
    this.restaurantId,
    this.restaurantName,
    this.lines = const [],
    this.notes = '',
  });

  final String? cafeteriaId;
  final String? cafeteriaName;
  final String? restaurantId;
  final String? restaurantName;
  final List<CartLine> lines;
  final String notes;

  bool get isEmpty => lines.isEmpty;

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
    String? cafeteriaId,
    String? cafeteriaName,
    String? restaurantId,
    String? restaurantName,
    List<CartLine>? lines,
    String? notes,
    bool clearCafeteria = false,
  }) {
    return CartState(
      cafeteriaId: clearCafeteria ? null : (cafeteriaId ?? this.cafeteriaId),
      cafeteriaName: clearCafeteria ? null : (cafeteriaName ?? this.cafeteriaName),
      restaurantId: clearCafeteria ? null : (restaurantId ?? this.restaurantId),
      restaurantName: clearCafeteria ? null : (restaurantName ?? this.restaurantName),
      lines: lines ?? this.lines,
      notes: notes ?? this.notes,
    );
  }
}
