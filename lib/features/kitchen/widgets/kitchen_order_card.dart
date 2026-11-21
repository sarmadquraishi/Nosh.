import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/kitchen_lanes.dart';
import '../../../core/utils/order_codes.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../models/cafe_order.dart';

class KitchenOrderCard extends StatelessWidget {
  const KitchenOrderCard({
    required this.order,
    required this.busy,
    required this.onAdvance,
    super.key,
  });

  final CafeOrder order;
  final bool busy;
  final VoidCallback? onAdvance;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final action = nextKitchenStatus(order.status);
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
              const Spacer(),
              ElapsedLabel(
                since: order.createdAtIsPending ? DateTime.now() : order.createdAt,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final line in order.items)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text('${line.quantity} × ${line.name}', style: text.titleMedium),
            ),
          if (order.notes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Note: ${order.notes}',
              style: text.bodyLarge?.copyWith(color: scheme.primary),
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
  const ElapsedLabel({required this.since, super.key});

  final DateTime since;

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
    final minutes = elapsed.inMinutes;
    final seconds = elapsed.inSeconds.remainder(60);
    final label = minutes <= 0 ? '${elapsed.inSeconds}s' : '${minutes}m ${seconds}s';
    return Text(
      label,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
    );
  }
}
