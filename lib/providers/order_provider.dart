import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/wait_time.dart';
import '../models/cafe_order.dart';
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

final cafeteriaLoadProvider = StreamProvider.family<int, String>((ref, cafeteriaId) {
  if (cafeteriaId.isEmpty) return Stream.value(0);
  return ref.watch(orderServiceProvider).watchTickets(cafeteriaId).map(countBusyTickets);
});
