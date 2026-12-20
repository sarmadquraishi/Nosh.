import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/checkout_limits.dart';
import '../models/cart.dart';
import '../models/menu_item.dart';

const int maxLineQuantity = 20;
const int maxCartLines = 20;

enum CartAddResult { added, unavailable, missingName, restaurantCap, cartFull }

class CartController extends Notifier<CartState> {
  @override
  CartState build() => const CartState();

  CartAddResult add(
    MenuItem item, {
    required String cafeteriaName,
    required String restaurantName,
  }) {
    if (!item.isAvailable) return CartAddResult.unavailable;
    final placeName = restaurantName.trim();
    final hallName = cafeteriaName.trim();
    if (placeName.isEmpty || hallName.isEmpty || item.restaurantId.isEmpty) {
      return CartAddResult.missingName;
    }

    final groups = state.groups;
    final known = groups.any((group) => group.restaurantId == item.restaurantId);
    if (!known && groups.length >= maxRestaurantsPerCheckout) {
      return CartAddResult.restaurantCap;
    }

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
      if (state.lines.length >= maxCartLines) return CartAddResult.cartFull;
      next.add(
        CartLine(
          item: item,
          quantity: 1,
          restaurantId: item.restaurantId,
          restaurantName: placeName,
          cafeteriaId: item.cafeteriaId,
          cafeteriaName: hallName,
        ),
      );
    }
    state = state.copyWith(lines: next);
    return CartAddResult.added;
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
    state = state.copyWith(lines: next);
  }

  void removeRestaurant(String restaurantId) {
    state = state.copyWith(
      lines: [
        for (final line in state.lines)
          if (line.restaurantId != restaurantId) line,
      ],
    );
  }

  void setNotes(String notes) => state = state.copyWith(notes: notes);

  void clear() => state = const CartState();
}

final cartProvider = NotifierProvider<CartController, CartState>(
  CartController.new,
);
