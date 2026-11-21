import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/order_codes.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/async_view.dart';
import '../../../models/cafe_order.dart';
import '../../../models/order_status.dart';
import '../../../providers/order_provider.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(myOrdersProvider);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: AsyncView(
        value: orders,
        onRetry: () => ref.invalidate(myOrdersProvider),
        isEmpty: (list) => list.isEmpty,
        emptyIcon: Icons.receipt_long_outlined,
        emptyTitle: 'No orders yet',
        emptyMessage: 'When you place an order, the ticket will live here.',
        data: (list) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(myOrdersProvider);
              await ref.read(myOrdersProvider.future);
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) {
                final order = list[index];
                return _OrderTile(
                  order: order,
                  text: text,
                  onTap: () => context.push(AppRoutes.ticket(order.id)),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({
    required this.order,
    required this.text,
    required this.onTap,
  });

  final CafeOrder order;
  final TextTheme text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final when = order.createdAtIsPending
        ? 'Just now'
        : DateFormat.MMMd().add_jm().format(order.createdAt);
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Token ${formatToken(order.tokenNo)}', style: text.titleMedium),
              const Spacer(),
              _StatusChip(status: order.status),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            order.restaurantName.isEmpty ? order.cafeteriaName : order.restaurantName,
            style: text.bodyLarge,
          ),
          if (order.restaurantName.isNotEmpty && order.cafeteriaName.isNotEmpty)
            Text(
              order.cafeteriaName,
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '$when · ${formatRupees(order.total)}',
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (background, foreground) = switch (status) {
      OrderStatus.ready => (scheme.primaryContainer, scheme.onPrimaryContainer),
      OrderStatus.cancelled => (scheme.errorContainer, scheme.onErrorContainer),
      OrderStatus.collected => (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
      _ => (scheme.secondaryContainer, scheme.onSecondaryContainer),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          status.label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }
}
