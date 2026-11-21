import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_user.dart';
import '../models/cafeteria.dart';
import '../models/menu_item.dart';
import '../models/restaurant.dart';
import '../services/cafeteria_service.dart';
import '../services/dev_seed_service.dart';
import '../services/menu_service.dart';
import '../services/restaurant_service.dart';
import '../services/user_service.dart';

final cafeteriaServiceProvider = Provider<CafeteriaService>(
  (ref) => CafeteriaService(),
);

final menuServiceProvider = Provider<MenuService>((ref) => MenuService());

final restaurantServiceProvider = Provider<RestaurantService>(
  (ref) => RestaurantService(),
);

final userServiceProvider = Provider<UserService>((ref) => UserService());

final usersProvider = StreamProvider<List<AppUser>>((ref) {
  return ref.watch(userServiceProvider).watchAll();
});

final kitchenStaffProvider = StreamProvider.family<List<AppUser>, String>((ref, restaurantId) {
  if (restaurantId.isEmpty) return Stream.value(const []);
  return ref.watch(userServiceProvider).watchKitchen(restaurantId);
});

final seedServiceProvider = Provider<DevSeedService>((ref) => DevSeedService());

final cafeteriasProvider = StreamProvider<List<Cafeteria>>((ref) {
  return ref.watch(cafeteriaServiceProvider).watchAll();
});

final cafeteriaProvider = StreamProvider.family<Cafeteria?, String>((ref, id) {
  return ref.watch(cafeteriaServiceProvider).watchOne(id);
});

final restaurantsProvider = StreamProvider<List<Restaurant>>((ref) {
  return ref.watch(restaurantServiceProvider).watchAll();
});

final restaurantProvider = StreamProvider.family<Restaurant?, String>((ref, id) {
  return ref.watch(restaurantServiceProvider).watchOne(id);
});

final cafeteriaRestaurantsProvider = StreamProvider.family<List<Restaurant>, String>((
  ref,
  cafeteriaId,
) {
  return ref.watch(restaurantServiceProvider).watchForCafeteria(cafeteriaId);
});

final menuProvider = StreamProvider.family<List<MenuItem>, String>((ref, id) {
  return ref.watch(menuServiceProvider).watchForCafeteria(id);
});

final restaurantMenuProvider = StreamProvider.family<List<MenuItem>, String>((ref, id) {
  return ref.watch(menuServiceProvider).watchForRestaurant(id);
});

final allMenuProvider = StreamProvider<List<MenuItem>>((ref) {
  return ref.watch(menuServiceProvider).watchAll();
});
