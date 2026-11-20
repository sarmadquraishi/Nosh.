import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cafeteria.dart';
import '../models/menu_item.dart';
import '../services/cafeteria_service.dart';
import '../services/dev_seed_service.dart';
import '../services/menu_service.dart';

final cafeteriaServiceProvider = Provider<CafeteriaService>(
  (ref) => CafeteriaService(),
);

final menuServiceProvider = Provider<MenuService>((ref) => MenuService());

final seedServiceProvider = Provider<DevSeedService>((ref) => DevSeedService());

final cafeteriasProvider = StreamProvider<List<Cafeteria>>((ref) {
  return ref.watch(cafeteriaServiceProvider).watchAll();
});

final cafeteriaProvider = StreamProvider.family<Cafeteria?, String>((ref, id) {
  return ref.watch(cafeteriaServiceProvider).watchOne(id);
});

final menuProvider = StreamProvider.family<List<MenuItem>, String>((ref, id) {
  return ref.watch(menuServiceProvider).watchForCafeteria(id);
});

final allMenuProvider = StreamProvider<List<MenuItem>>((ref) {
  return ref.watch(menuServiceProvider).watchAll();
});
