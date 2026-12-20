import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/checkout_guard.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/cart.dart';

/// Grouped cart lines, per-restaurant subtotals, warnings, and the grand total.
class CartGroupedSummary extends StatelessWidget {
  const CartGroupedSummary({
    required this.groups,
    required this.grandTotal,
    required this.blocks,
    this.onDecrease,
    this.onIncrease,
    this.onRemoveItem,
    this.onRemoveRestaurant,
    super.key,
  });

  final List<CartGroup> groups;
  final int grandTotal;
  final List<CheckoutBlock> blocks;
  final void Function(String itemId, int quantity)? onDecrease;
  final void Function(String itemId, int quantity)? onIncrease;
  final void Function(String itemId)? onRemoveItem;
  final void Function(String restaurantId)? onRemoveRestaurant;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final group in groups) ...[
          Text(group.restaurantName, style: text.titleMedium),
          Text(
            group.cafeteriaName,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final line in group.lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(line.item.name, style: text.bodyLarge),
                        Text(
                          formatRupees(line.lineTotalAmount),
                          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  if (onDecrease != null && onIncrease != null) ...[
                    IconButton(
                      tooltip: 'Decrease',
                      onPressed: () => onDecrease!(line.item.id, line.quantity - 1),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text('${line.quantity}', style: text.titleMedium),
                    IconButton(
                      tooltip: 'Increase',
                      onPressed: () => onIncrease!(line.item.id, line.quantity + 1),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ] else
                    Text('${line.quantity} ×', style: text.bodyLarge),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Text('Subtotal', style: text.titleSmall),
              const Spacer(),
              Text(formatRupees(group.subtotal), style: text.titleSmall),
            ],
          ),
          for (final block in blocks)
            if (block.restaurantId == group.restaurantId) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                block.message,
                style: text.bodyMedium?.copyWith(color: scheme.error),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: block.itemId == null
                      ? (onRemoveRestaurant == null
                          ? null
                          : () => onRemoveRestaurant!(group.restaurantId))
                      : (onRemoveItem == null ? null : () => onRemoveItem!(block.itemId!)),
                  child: Text(block.itemId == null ? 'Remove restaurant' : 'Remove item'),
                ),
              ),
            ],
          const Divider(),
        ],
        Row(
          children: [
            Text('Grand total', style: text.titleMedium),
            const Spacer(),
            Text(
              formatRupees(grandTotal),
              style: text.titleLarge?.copyWith(color: scheme.primary),
            ),
          ],
        ),
      ],
    );
  }
}
