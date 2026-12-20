import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/order_codes.dart';
import '../../../core/utils/ticket_heading.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/order_provider.dart';

class OwnerOrdersScreen extends ConsumerWidget {
  const OwnerOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurantId = ref.watch(currentUserProvider)?.restaurantId;
    if (restaurantId == null) {
      return const EmptyView(
        icon: Icons.receipt_long_outlined,
        title: 'No restaurant assigned',
        message: 'Order history appears after an admin assigns this account.',
      );
    }
    final orders = ref.watch(kitchenOrdersProvider(restaurantId));
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return AsyncView(
      value: orders,
      onRetry: () => ref.invalidate(kitchenOrdersProvider(restaurantId)),
      isEmpty: (list) => list.isEmpty,
      emptyIcon: Icons.receipt_long_outlined,
      emptyTitle: 'No orders yet',
      emptyMessage: 'Tickets for this restaurant will show up here.',
      data: (list) {
        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final order = list[index];
            final when = order.createdAtIsPending
                ? 'Just now'
                : formatClockMinutes(order.createdAt.hour * 60 + order.createdAt.minute);
            final heading = ticketHeading(
              restaurantName: order.restaurantName,
              cafeteriaName: order.cafeteriaName,
            );
            return ListTile(
              title: Text('${heading.title} · Token ${formatToken(order.tokenNo)} · ${order.status.name}'),
              subtitle: Text(
                '${heading.cafeteria == null ? '' : '${heading.cafeteria} · '}$when · ${order.items.length} items',
                style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
              trailing: Text(formatRupees(order.total), style: text.titleMedium),
            );
          },
        );
      },
    );
  }
}
