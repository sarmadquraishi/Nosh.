import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../providers/catalog_provider.dart';
import '../widgets/restaurant_card.dart';

class RestaurantListScreen extends ConsumerWidget {
  const RestaurantListScreen({required this.cafeteriaId, super.key});

  final String cafeteriaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hall = ref.watch(cafeteriaProvider(cafeteriaId));
    final restaurants = ref.watch(cafeteriaRestaurantsProvider(cafeteriaId));
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return hall.when(
      skipLoadingOnReload: true,
      loading: () => const Scaffold(body: LoadingView()),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          message: friendlyDataError(error),
          onRetry: () => ref.invalidate(cafeteriaProvider(cafeteriaId)),
        ),
      ),
      data: (place) {
        if (place == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyView(
              icon: Icons.storefront_outlined,
              title: 'Cafeteria not found',
              message: 'It may have been removed.',
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(title: Text(place.name)),
          body: AsyncView(
            value: restaurants,
            onRetry: () => ref.invalidate(cafeteriaRestaurantsProvider(cafeteriaId)),
            isEmpty: (list) => list.isEmpty,
            emptyIcon: Icons.restaurant_outlined,
            emptyTitle: 'No restaurants yet',
            emptyMessage: 'This cafeteria does not have a stall menu yet.',
            data: (list) {
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.xl,
                ),
                itemCount: list.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(place.location, style: text.titleMedium),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Choose a restaurant. Your cart stays with that stall.',
                          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    );
                  }
                  final restaurant = list[index - 1];
                  return RestaurantCard(
                    restaurant: restaurant,
                    index: index - 1,
                    onTap: () => context.push(
                      AppRoutes.restaurantMenu(cafeteriaId, restaurant.id),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
