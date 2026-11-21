import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/busy_level.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/wait_time.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/food_image.dart';
import '../../../models/cafeteria.dart';
import '../../../providers/order_provider.dart';

class CafeteriaCard extends ConsumerWidget {
  const CafeteriaCard({
    required this.cafeteria,
    required this.onTap,
    this.index = 0,
    super.key,
  });

  final Cafeteria cafeteria;
  final VoidCallback onTap;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final active = ref.watch(cafeteriaLoadProvider(cafeteria.id)).value ?? 0;
    final level = busyLevelFor(active);
    final colors = _busyColors(scheme, level);
    final hours =
        '${formatClockMinutes(cafeteria.openMinutes)} – ${formatClockMinutes(cafeteria.closeMinutes)}';
    final wait = estimateWaitMinutes(
      activeOrders: active,
      avgPrepMinutes: cafeteria.avgPrepMinutes,
    );

    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Hero(
            tag: 'cafeteria-${cafeteria.id}',
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppSpacing.radius),
              ),
              child: SizedBox(
                height: 148,
                width: double.infinity,
                child: FoodImage(url: cafeteria.imageUrl),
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
                    Expanded(child: Text(cafeteria.name, style: text.titleLarge)),
                    _Badge(
                      label: cafeteria.isOpen ? busyLabel(level) : 'Closed',
                      background: cafeteria.isOpen
                          ? colors.$1
                          : scheme.surfaceContainerHighest,
                      foreground: cafeteria.isOpen
                          ? colors.$2
                          : scheme.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  cafeteria.location,
                  style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(cafeteria.description, style: text.bodyMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  cafeteria.isOpen
                      ? '$hours · about $wait min'
                      : 'Closed · $hours',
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

(Color, Color) _busyColors(ColorScheme scheme, BusyLevel level) {
  return switch (level) {
    BusyLevel.quiet => (scheme.secondaryContainer, scheme.onSecondaryContainer),
    BusyLevel.steady => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
    BusyLevel.busy => (scheme.errorContainer, scheme.onErrorContainer),
  };
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }
}
