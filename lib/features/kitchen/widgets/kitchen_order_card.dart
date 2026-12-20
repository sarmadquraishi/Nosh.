import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/kitchen_lanes.dart';
import '../../../models/payment.dart';
import '../../../core/utils/order_codes.dart';
import '../../../core/utils/ticket_heading.dart';
import '../../../core/utils/wait_tone.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../models/cafe_order.dart';

class KitchenOrderCard extends StatelessWidget {
  const KitchenOrderCard({
    required this.order,
    required this.busy,
    required this.now,
    required this.onAdvance,
    this.onPaymentCheck,
    super.key,
  });

  final CafeOrder order;
  final bool busy;
  final DateTime now;
  final VoidCallback? onAdvance;
  final VoidCallback? onPaymentCheck;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final action = nextKitchenStatus(order.status);
    final promoted = isPromotedScheduled(order, now);
    final heading = ticketHeading(
      restaurantName: order.restaurantName,
      cafeteriaName: order.cafeteriaName,
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formatToken(order.tokenNo),
                style: text.displaySmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: ElapsedLabel(
                      since: order.createdAtIsPending ? DateTime.now() : order.createdAt,
                      color: WaitColors.of(
                        waitToneFor(
                          DateTime.now().difference(
                            order.createdAtIsPending ? DateTime.now() : order.createdAt,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (promoted) ...[
            const SizedBox(height: AppSpacing.sm),
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  'SCHEDULED · ${DateFormat.jm().format(order.pickupTime!)}',
                  style: text.labelLarge?.copyWith(
                    color: scheme.onTertiaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
          if (order.paymentStatus == PaymentStatus.cashDue) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Cash due ${formatRupees(order.total)}',
              style: text.titleSmall?.copyWith(color: scheme.tertiary),
            ),
          ],
          if (order.paymentStatus == PaymentStatus.awaitingVerification) ...[
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Payment check',
              variant: AppButtonVariant.outlined,
              onPressed: onPaymentCheck,
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          Text(heading.title, style: text.titleMedium),
          Text(
            '${order.paymentMethod.label} · ${order.paymentStatus.label}',
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          if (heading.cafeteria != null)
            Text(
              heading.cafeteria!,
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          const SizedBox(height: AppSpacing.sm),
          for (final line in order.items)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text('${line.quantity} × ${line.name}', style: text.titleMedium),
            ),
          if (order.notes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Text(
                  'Note: ${order.notes}',
                  style: text.bodyLarge?.copyWith(color: scheme.onPrimaryContainer),
                ),
              ),
            ),
          ],
          if (order.pickupTime != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Pickup ${DateFormat.jm().format(order.pickupTime!)}',
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: kitchenActionLabel(order.status),
              loading: busy,
              onPressed: onAdvance,
            ),
          ],
        ],
      ),
    );
  }
}

class ElapsedLabel extends StatefulWidget {
  const ElapsedLabel({required this.since, this.color, super.key});

  final DateTime since;
  final Color? color;

  @override
  State<ElapsedLabel> createState() => _ElapsedLabelState();
}

class _ElapsedLabelState extends State<ElapsedLabel> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = DateTime.now().difference(widget.since);
    final label = formatKitchenDuration(elapsed.isNegative ? Duration.zero : elapsed);
    return Text(
      label,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: widget.color ?? Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
    );
  }
}
