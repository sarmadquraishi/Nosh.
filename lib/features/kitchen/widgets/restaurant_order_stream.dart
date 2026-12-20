import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../models/cafe_order.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/order_provider.dart';

/// Live orders for the signed-in restaurant. Screens supply the page body.
class RestaurantOrderStream extends ConsumerWidget {
  const RestaurantOrderStream({required this.builder, super.key});

  final Widget Function(List<CafeOrder> orders) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurantId = ref.watch(currentUserProvider)?.restaurantId;
    if (restaurantId == null || restaurantId.isEmpty) {
      return const EmptyView(
        icon: Icons.store_mall_directory_outlined,
        title: 'No restaurant assigned',
        message: 'Set restaurantId on this account in the Firebase console.',
      );
    }
    final orders = ref.watch(kitchenOrdersProvider(restaurantId));
    return AsyncView<List<CafeOrder>>(
      value: orders,
      onRetry: () => ref.invalidate(kitchenOrdersProvider(restaurantId)),
      data: builder,
    );
  }
}
