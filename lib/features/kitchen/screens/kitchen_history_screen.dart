import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/kitchen_history.dart';
import '../../../core/utils/order_codes.dart';
import '../../../core/utils/ticket_heading.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../models/cafe_order.dart';
import '../../../models/order_status.dart';
import '../../../providers/order_provider.dart';
import '../widgets/restaurant_order_stream.dart';

class KitchenHistoryScreen extends ConsumerStatefulWidget {
  const KitchenHistoryScreen({super.key});

  @override
  ConsumerState<KitchenHistoryScreen> createState() => _KitchenHistoryScreenState();
}

class _KitchenHistoryScreenState extends ConsumerState<KitchenHistoryScreen> {
  final TextEditingController _search = TextEditingController();
  HistoryWindow _window = HistoryWindow.today;

  @override
  void initState() {
    super.initState();
    _search.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(nowProvider).value ?? DateTime.now();
    return RestaurantOrderStream(
      builder: (orders) {
        final visible = filterHistory(
          orders: orders,
          window: _window,
          now: now,
          tokenQuery: _search.text,
        );
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final window in HistoryWindow.values)
                        FilterChip(
                          label: Text(historyWindowLabel(window)),
                          selected: _window == window,
                          onSelected: (_) => setState(() => _window = window),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _search,
                    label: 'Search by token',
                    prefixIcon: Icons.search_rounded,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.search,
                  ),
                ],
              ),
            ),
            Expanded(
              child: visible.isEmpty
                  ? EmptyView(
                      icon: Icons.history_rounded,
                      title: 'No tickets',
                      message: _search.text.trim().isEmpty
                          ? 'Collected and cancelled tickets for this range show up here.'
                          : 'No token matches that search.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.sm,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ),
                      itemCount: visible.length,
                      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) => _HistoryCard(order: visible[index]),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.order});

  final CafeOrder order;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final heading = ticketHeading(
      restaurantName: order.restaurantName,
      cafeteriaName: order.cafeteriaName,
    );
    final stamp = historyStamp(order);
    final when = DateFormat.MMMd().add_jm().format(stamp);
    final label = order.status == OrderStatus.collected ? 'Collected $when' : 'Cancelled $when';
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(formatToken(order.tokenNo), style: text.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(heading.title, style: text.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          for (final line in order.items)
            Text('${line.quantity} × ${line.name}', style: text.bodyLarge),
          if (order.items.isEmpty)
            Text('No items', style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
          const SizedBox(height: AppSpacing.sm),
          Text(formatRupees(order.total), style: text.titleSmall),
          Text(label, style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}
