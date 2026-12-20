import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/pickup_code.dart';
import '../core/utils/wait_time.dart';
import '../models/cafe_order.dart';
import '../models/order_ticket.dart';
import '../services/order_service.dart';
import 'auth_provider.dart';

final orderServiceProvider = Provider<OrderService>((ref) => OrderService());

final myOrdersProvider = StreamProvider<List<CafeOrder>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const []);
  return ref.watch(orderServiceProvider).watchForUser(user.id);
});

typedef OrderWindow = ({DateTime start, DateTime end});
typedef RestaurantWindow = ({String restaurantId, DateTime start, DateTime end});

final recentOrdersProvider = FutureProvider.family<List<CafeOrder>, OrderWindow>((ref, window) {
  return ref.watch(orderServiceProvider).fetchSince(window.start, window.end);
});

final restaurantOrdersProvider =
    FutureProvider.family<List<CafeOrder>, RestaurantWindow>((ref, window) {
  return ref.watch(orderServiceProvider).fetchForRestaurant(
        window.restaurantId,
        window.start,
        window.end,
      );
});

final orderProvider = StreamProvider.family<CafeOrder?, String>((ref, id) {
  return ref.watch(orderServiceProvider).watchOne(id);
});

final kitchenOrdersProvider = StreamProvider.family<List<CafeOrder>, String>((
  ref,
  restaurantId,
) {
  return ref.watch(orderServiceProvider).watchForRestaurant(restaurantId);
});

final kitchenArrivalsProvider = StreamProvider.family<List<CafeOrder>, String>((
  ref,
  restaurantId,
) {
  return ref.watch(orderServiceProvider).watchArrivals(restaurantId);
});

final paymentProofProvider = StreamProvider.family<Map<String, Object?>?, String>((ref, orderGroupId) {
  if (orderGroupId.isEmpty) return Stream.value(null);
  return ref.watch(orderServiceProvider).watchPaymentProof(orderGroupId);
});

final pickupCodeProvider = StreamProvider.family<String?, String>((ref, orderId) {
  return ref.watch(orderServiceProvider).watchPickupCode(orderId);
});

final pickupLockoutProvider = Provider<PickupLockout>((ref) => PickupLockout());

final nowProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  await for (final _ in Stream.periodic(const Duration(seconds: 15))) {
    yield DateTime.now();
  }
});

final cafeteriaTicketsProvider = StreamProvider.family<List<OrderTicket>, String>((ref, cafeteriaId) {
  if (cafeteriaId.isEmpty) return Stream.value(const []);
  return ref.watch(orderServiceProvider).watchTickets(cafeteriaId);
});

final restaurantTicketsProvider = StreamProvider.family<List<OrderTicket>, String>((
  ref,
  restaurantId,
) {
  if (restaurantId.isEmpty) return Stream.value(const []);
  return ref.watch(orderServiceProvider).watchRestaurantTickets(restaurantId);
});

final restaurantLoadProvider = Provider.family<int, String>((ref, restaurantId) {
  final now = ref.watch(nowProvider).value ?? DateTime.now();
  final tickets =
      ref.watch(restaurantTicketsProvider(restaurantId)).value ?? const <OrderTicket>[];
  return countBusyTickets(tickets, now);
});

final cafeteriaLoadProvider = Provider.family<int, String>((ref, cafeteriaId) {
  final now = ref.watch(nowProvider).value ?? DateTime.now();
  final tickets = ref.watch(cafeteriaTicketsProvider(cafeteriaId)).value ?? const <OrderTicket>[];
  return countBusyTickets(tickets, now);
});
