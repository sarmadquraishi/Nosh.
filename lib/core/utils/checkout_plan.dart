import '../../models/cart.dart';
import 'order_codes.dart';

/// One restaurant's order inside a checkout, before it is written.
class CheckoutOrderPlan {
  const CheckoutOrderPlan({
    required this.restaurantId,
    required this.restaurantName,
    required this.cafeteriaId,
    required this.cafeteriaName,
    required this.lines,
    required this.total,
    required this.tokenNo,
    required this.counterId,
    required this.orderGroupId,
  });

  final String restaurantId;
  final String restaurantName;
  final String cafeteriaId;
  final String cafeteriaName;
  final List<CartLine> lines;
  final int total;
  final int tokenNo;
  final String counterId;
  final String orderGroupId;
}

/// Splits a cart into one plan per restaurant. Tokens are per restaurant per day.
List<CheckoutOrderPlan> planCheckout({
  required List<CartGroup> groups,
  required Map<String, int> lastTokenByRestaurant,
  required DateTime now,
  required String orderGroupId,
}) {
  return [
    for (final group in groups)
      CheckoutOrderPlan(
        restaurantId: group.restaurantId,
        restaurantName: group.restaurantName,
        cafeteriaId: group.cafeteriaId,
        cafeteriaName: group.cafeteriaName,
        lines: group.lines,
        total: group.subtotal,
        tokenNo: (lastTokenByRestaurant[group.restaurantId] ?? 0) + 1,
        counterId: dailyCounterId(group.restaurantId, now),
        orderGroupId: orderGroupId,
      ),
  ];
}
