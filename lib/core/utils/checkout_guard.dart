import '../../models/cart.dart';
import '../../models/menu_item.dart';
import '../../models/restaurant.dart';
import '../constants/checkout_limits.dart';
import 'pickup_time.dart';

/// A restaurant as checkout needs it. Hours are minutes from midnight.
class RestaurantSnapshot {
  const RestaurantSnapshot({
    required this.id,
    required this.name,
    required this.isOpen,
    required this.openMinutes,
    required this.closeMinutes,
    required this.avgPrepMinutes,
  });

  final String id;
  final String name;
  final bool isOpen;
  final int openMinutes;
  final int closeMinutes;
  final int avgPrepMinutes;
}

/// Why checkout cannot be placed yet.
class CheckoutBlock {
  const CheckoutBlock({
    required this.restaurantId,
    required this.message,
    this.itemId,
  });

  final String restaurantId;

  /// Set when one dish must be removed. Null means the whole restaurant.
  final String? itemId;
  final String message;
}

/// True when the stall is marked closed or the clock is outside its hours.
bool restaurantClosedNow({
  required bool isOpen,
  required int openMinutes,
  required int closeMinutes,
  required DateTime now,
}) {
  if (!isOpen) return true;
  final minutes = now.hour * 60 + now.minute;
  return minutes < openMinutes || minutes >= closeMinutes;
}

/// Blocks for a cart. [checkHours] is true for "order now" and false when
/// the student is choosing a later pickup inside today's hours.
List<CheckoutBlock> checkoutBlocks({
  required List<CartLine> lines,
  required List<RestaurantSnapshot> restaurants,
  required Map<String, bool> availabilityByItemId,
  required DateTime now,
  bool checkHours = true,
  int restaurantCap = maxRestaurantsPerCheckout,
}) {
  final groups = groupCartLines(lines);
  if (groups.isEmpty) return const [];

  final byId = <String, RestaurantSnapshot>{
    for (final place in restaurants) place.id: place,
  };
  final blocks = <CheckoutBlock>[];

  if (groups.length > restaurantCap) {
    for (final group in groups.skip(restaurantCap)) {
      blocks.add(
        CheckoutBlock(
          restaurantId: group.restaurantId,
          message:
              '${group.restaurantName} is over the $restaurantCap-restaurant limit. Remove it to check out.',
        ),
      );
    }
  }

  for (final group in groups) {
    final place = byId[group.restaurantId];
    if (place == null) {
      blocks.add(
        CheckoutBlock(
          restaurantId: group.restaurantId,
          message: '${group.restaurantName} is no longer listed. Remove it to check out.',
        ),
      );
      continue;
    }
    final closed = checkHours
        ? restaurantClosedNow(
            isOpen: place.isOpen,
            openMinutes: place.openMinutes,
            closeMinutes: place.closeMinutes,
            now: now,
          )
        : !place.isOpen;
    if (closed) {
      blocks.add(
        CheckoutBlock(
          restaurantId: group.restaurantId,
          message: '${group.restaurantName} is closed. Remove it to check out.',
        ),
      );
      continue;
    }
    for (final line in group.lines) {
      final available = availabilityByItemId[line.item.id];
      if (available == true) continue;
      blocks.add(
        CheckoutBlock(
          restaurantId: group.restaurantId,
          itemId: line.item.id,
          message:
              '${line.item.name} at ${group.restaurantName} is sold out. Remove it to check out.',
        ),
      );
    }
  }
  return blocks;
}

class CartReview {
  const CartReview({
    required this.ready,
    required this.blocks,
    required this.places,
  });

  final bool ready;
  final List<CheckoutBlock> blocks;
  final List<RestaurantSnapshot> places;
}

/// Live closed and sold-out checks. [ready] is false until both lists have loaded.
CartReview reviewCart({
  required List<CartLine> lines,
  required Iterable<Restaurant>? restaurants,
  required Iterable<MenuItem>? menu,
  required DateTime now,
  bool checkHours = true,
}) {
  if (restaurants == null || menu == null) {
    return const CartReview(ready: false, blocks: [], places: []);
  }
  final places = [
    for (final place in restaurants)
      RestaurantSnapshot(
        id: place.id,
        name: place.name,
        isOpen: place.isOpen,
        openMinutes: place.openMinutes,
        closeMinutes: place.closeMinutes,
        avgPrepMinutes: place.avgPrepMinutes,
      ),
  ];
  return CartReview(
    ready: true,
    places: places,
    blocks: checkoutBlocks(
      lines: lines,
      restaurants: places,
      availabilityByItemId: {for (final item in menu) item.id: item.isAvailable},
      now: now,
      checkHours: checkHours,
    ),
  );
}

/// Pickup problems for every restaurant, each prefixed with the stall name.
List<String> scheduleProblems({
  required List<CartGroup> groups,
  required List<RestaurantSnapshot> restaurants,
  required DateTime pickup,
  required DateTime now,
}) {
  final byId = <String, RestaurantSnapshot>{
    for (final place in restaurants) place.id: place,
  };
  final problems = <String>[];
  for (final group in groups) {
    final place = byId[group.restaurantId];
    if (place == null) {
      problems.add('${group.restaurantName} is no longer listed.');
      continue;
    }
    final problem = pickupProblem(
      pickup: pickup,
      now: now,
      isOpen: place.isOpen,
      openMinutes: place.openMinutes,
      closeMinutes: place.closeMinutes,
    );
    if (problem != null) problems.add('${group.restaurantName}: $problem');
  }
  return problems;
}
