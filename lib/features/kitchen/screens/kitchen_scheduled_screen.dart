import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/kitchen_lanes.dart';
import '../../../core/utils/order_codes.dart';
import '../../../core/utils/payment_flow.dart';
import '../../../core/utils/ticket_heading.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../models/cafe_order.dart';
import '../../../providers/order_provider.dart';
import '../widgets/restaurant_order_stream.dart';

class KitchenScheduledScreen extends ConsumerStatefulWidget {
  const KitchenScheduledScreen({super.key});

  @override
  ConsumerState<KitchenScheduledScreen> createState() => _KitchenScheduledScreenState();
}

class _KitchenScheduledScreenState extends ConsumerState<KitchenScheduledScreen> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(nowProvider).value ?? DateTime.now();
    return RestaurantOrderStream(
      builder: (orders) {
        final scheduled = scheduledAheadOrders(
          [for (final order in orders) if (!hiddenFromKitchen(order)) order],
          now,
        );
        if (scheduled.isEmpty) {
          return const EmptyView(
            icon: Icons.schedule_rounded,
            title: 'Nothing scheduled',
            message: 'Future pickups stay here until 10 minutes before their time.',
          );
        }
        final groups = groupScheduledByHour(scheduled);
        final clock = DateTime.now();
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            for (final group in groups) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm, top: AppSpacing.sm),
                child: Text(
                  _hourLabel(group.hourStart, now),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final order in group.orders) ...[
                _ScheduledRow(order: order, clock: clock),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          ],
        );
      },
    );
  }

  String _hourLabel(DateTime hour, DateTime now) {
    final clock = DateFormat.jm().format(hour);
    final sameDay = hour.year == now.year && hour.month == now.month && hour.day == now.day;
    if (sameDay) return clock;
    return '${DateFormat.MMMd().format(hour)} · $clock';
  }
}

class _ScheduledRow extends StatelessWidget {
  const _ScheduledRow({required this.order, required this.clock});

  final CafeOrder order;
  final DateTime clock;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final pickup = order.pickupTime!;
    final heading = ticketHeading(
      restaurantName: order.restaurantName,
      cafeteriaName: order.cafeteriaName,
    );
    final countdown = pickup.difference(clock);
    final untilNew = timeUntilPromotion(pickup, clock);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(formatToken(order.tokenNo), style: text.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(heading.title, style: text.titleMedium),
          if (heading.cafeteria != null)
            Text(
              heading.cafeteria!,
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          const SizedBox(height: AppSpacing.sm),
          for (final line in order.items)
            Text('${line.quantity} × ${line.name}', style: text.bodyLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Pickup ${DateFormat.jm().format(pickup)}',
            style: text.titleSmall,
          ),
          Text(
            formatKitchenDuration(countdown.isNegative ? Duration.zero : countdown),
            style: text.titleMedium?.copyWith(color: scheme.primary),
          ),
          Text(
            movesToNewLabel(untilNew),
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
