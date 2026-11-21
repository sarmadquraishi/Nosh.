import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/busy_level.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/wait_time.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/food_image.dart';
import '../../../models/restaurant.dart';
import '../../../providers/order_provider.dart';

class RestaurantCard extends ConsumerWidget {
  const RestaurantCard({
    required this.restaurant,
    required this.onTap,
    this.index = 0,
    super.key,
  });

  final Restaurant restaurant;
  final VoidCallback onTap;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final active = ref.watch(restaurantLoadProvider(restaurant.id));
    final level = busyLevelFor(active);
    final open = restaurant.isOpen;
    final hours =
        '${formatClockMinutes(restaurant.openMinutes)} – ${formatClockMinutes(restaurant.closeMinutes)}';
    final wait = estimateWaitMinutes(
      activeOrders: active,
      avgPrepMinutes: restaurant.avgPrepMinutes,
    );
    final badgeBackground = open ? scheme.secondaryContainer : scheme.surfaceContainerHighest;
    final badgeForeground = open ? scheme.onSecondaryContainer : scheme.onSurfaceVariant;

    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Hero(
            tag: 'restaurant-${restaurant.id}',
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppSpacing.radius),
              ),
              child: SizedBox(
                height: 140,
                width: double.infinity,
                child: FoodImage(url: restaurant.imageUrl),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(restaurant.name, style: text.titleLarge)),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: open && level == BusyLevel.busy
                            ? scheme.errorContainer
                            : badgeBackground,
                        borderRadius: BorderRadius.circular(AppSpacing.radius),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm + 2,
                          vertical: AppSpacing.xs,
                        ),
                        child: Text(
                          open ? busyLabel(level) : 'Closed',
                          style: text.labelMedium?.copyWith(
                            color: open && level == BusyLevel.busy
                                ? scheme.onErrorContainer
                                : badgeForeground,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(restaurant.description, style: text.bodyMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  open ? '$hours · about $wait min' : 'Closed · $hours',
                  style: text.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 320.ms, delay: (40 * index.clamp(0, 8)).ms)
        .slideY(begin: 0.06, end: 0);
  }
}
