import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/food_image.dart';
import '../../../models/menu_item.dart';

class MenuItemCard extends StatelessWidget {
  const MenuItemCard({
    required this.item,
    this.onAdd,
    this.quantityInCart = 0,
    super.key,
  });

  final MenuItem item;
  final VoidCallback? onAdd;
  final int quantityInCart;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onAdd,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(AppSpacing.radius),
            ),
            child: SizedBox(
              width: 104,
              height: 104,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'item-${item.id}',
                    child: FoodImage(url: item.imageUrl),
                  ),
                  if (!item.isAvailable)
                    ColoredBox(
                      color: scheme.scrim.withValues(alpha: 0.55),
                      child: Center(
                        child: Text(
                          'Sold out',
                          style: text.labelLarge?.copyWith(
                            color: scheme.onPrimary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name, style: text.titleMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    item.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Text(
                        formatRupees(item.price),
                        style: text.titleSmall?.copyWith(color: scheme.primary),
                      ),
                      const Spacer(),
                      if (quantityInCart > 0) ...[
                        Text('$quantityInCart', style: text.labelLarge),
                        const SizedBox(width: AppSpacing.sm),
                      ],
                      _DietTag(veg: item.isVeg),
                      const SizedBox(width: AppSpacing.xs),
                      Icon(
                        Icons.add_circle_rounded,
                        color: onAdd == null ? scheme.outline : scheme.primary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DietTag extends StatelessWidget {
  const _DietTag({required this.veg});

  final bool veg;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = veg ? scheme.secondaryContainer : scheme.surfaceContainerHighest;
    final foreground = veg ? scheme.onSecondaryContainer : scheme.onSurfaceVariant;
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
          veg ? 'Veg' : 'Non-veg',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }
}
