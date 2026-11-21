import 'package:flutter_riverpod/flutter_riverpod.dart';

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

final recentOrdersProvider = StreamProvider<List<CafeOrder>>((ref) {
  final start = DateTime.now().subtract(const Duration(days: 30));
  return ref.watch(orderServiceProvider).watchSince(start);
});

final orderProvider = StreamProvider.family<CafeOrder?, String>((ref, id) {
  return ref.watch(orderServiceProvider).watchOne(id);
});

final kitchenOrdersProvider = StreamProvider.family<List<CafeOrder>, String>((
  ref,
  cafeteriaId,
) {
  return ref.watch(orderServiceProvider).watchForCafeteria(cafeteriaId);
});

final kitchenArrivalsProvider = StreamProvider.family<List<CafeOrder>, String>((
  ref,
  cafeteriaId,
) {
  return ref.watch(orderServiceProvider).watchArrivals(cafeteriaId);
});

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

final cafeteriaLoadProvider = Provider.family<int, String>((ref, cafeteriaId) {
  final now = ref.watch(nowProvider).value ?? DateTime.now();
  final tickets = ref.watch(cafeteriaTicketsProvider(cafeteriaId)).value ?? const <OrderTicket>[];
  return countBusyTickets(tickets, now);
});
