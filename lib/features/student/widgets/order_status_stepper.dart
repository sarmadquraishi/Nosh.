import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../models/order_status.dart';

class OrderStatusStepper extends StatelessWidget {
  const OrderStatusStepper({required this.status, super.key});

  final OrderStatus status;

  static const _steps = ['Pending', 'Preparing', 'Ready', 'Collected'];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    if (status == OrderStatus.cancelled) {
      return Text(
        'This order was cancelled.',
        style: text.titleMedium?.copyWith(color: scheme.error),
      );
    }
    final current = status.stepIndex;
    return Row(
      children: [
        for (var index = 0; index < _steps.length; index++) ...[
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: index <= current ? scheme.primary : scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppSpacing.radius),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _steps[index],
                  textAlign: TextAlign.center,
                  style: text.labelMedium?.copyWith(
                    color: index <= current ? scheme.primary : scheme.onSurfaceVariant,
                    fontWeight: index == current ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (index != _steps.length - 1) const SizedBox(width: AppSpacing.xs),
        ],
      ],
    );
  }
}
