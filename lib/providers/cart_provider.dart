import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cart.dart';
import '../models/menu_item.dart';

const int maxLineQuantity = 20;
const int maxCartLines = 20;

class CartController extends Notifier<CartState> {
  @override
  CartState build() => const CartState();

  bool blocksRestaurant(String restaurantId) {
    final current = state.restaurantId;
    return current != null && current != restaurantId && state.lines.isNotEmpty;
  }

  void add(
    MenuItem item, {
    required String cafeteriaName,
    required String restaurantName,
  }) {
    if (!item.isAvailable) return;
    if (blocksRestaurant(item.restaurantId)) return;

    final next = <CartLine>[];
    var found = false;
    for (final line in state.lines) {
      if (line.item.id == item.id) {
        found = true;
        final quantity = line.quantity >= maxLineQuantity
            ? maxLineQuantity
            : line.quantity + 1;
        next.add(line.copyWith(quantity: quantity));
      } else {
        next.add(line);
      }
    }
    if (!found) {
      if (state.lines.length >= maxCartLines) return;
      next.add(CartLine(item: item, quantity: 1));
    }
    state = state.copyWith(
      cafeteriaId: item.cafeteriaId,
      cafeteriaName: cafeteriaName,
      restaurantId: item.restaurantId,
      restaurantName: restaurantName,
      lines: next,
    );
  }

  void replaceWith(
    MenuItem item, {
    required String cafeteriaName,
    required String restaurantName,
  }) {
    if (!item.isAvailable) return;
    state = CartState(
      cafeteriaId: item.cafeteriaId,
      cafeteriaName: cafeteriaName,
      restaurantId: item.restaurantId,
      restaurantName: restaurantName,
      lines: [CartLine(item: item, quantity: 1)],
    );
  }

  void setQuantity(String itemId, int quantity) {
    final next = <CartLine>[];
    for (final line in state.lines) {
      if (line.item.id != itemId) {
        next.add(line);
        continue;
      }
      if (quantity > 0) {
        final capped = quantity > maxLineQuantity ? maxLineQuantity : quantity;
        next.add(line.copyWith(quantity: capped));
      }
    }
    state = state.copyWith(lines: next, clearCafeteria: next.isEmpty);
  }

  void setNotes(String notes) => state = state.copyWith(notes: notes);

  void clear() => state = const CartState();
}

final cartProvider = NotifierProvider<CartController, CartState>(
  CartController.new,
);
