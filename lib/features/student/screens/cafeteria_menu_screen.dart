import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/menu_categories.dart';
import '../../../core/utils/menu_filters.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/food_image.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../models/menu_item.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/catalog_provider.dart';
import '../widgets/cart_sheet.dart';
import '../widgets/menu_item_card.dart';

class RestaurantMenuScreen extends ConsumerStatefulWidget {
  const RestaurantMenuScreen({required this.restaurantId, super.key});

  final String restaurantId;

  @override
  ConsumerState<RestaurantMenuScreen> createState() => _RestaurantMenuScreenState();
}

class _RestaurantMenuScreenState extends ConsumerState<RestaurantMenuScreen> {
  final _search = TextEditingController();
  String? _category;

  @override
  void initState() {
    super.initState();
    _search.addListener(_onSearch);
  }

  void _onSearch() {
    if (mounted) setState(() {});
  }

  Future<void> _addItem(MenuItem item, String cafeteriaName) async {
    final cart = ref.read(cartProvider);
    final controller = ref.read(cartProvider.notifier);
    final restaurantName = _restaurantName(item.restaurantId);
    if (controller.blocksRestaurant(item.restaurantId)) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Switch restaurant?'),
          content: Text(
            'Your cart is for ${cart.restaurantName ?? 'another restaurant'}. Replace it with items from $restaurantName?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep cart'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Replace'),
            ),
          ],
        ),
      );
      if (replace == true) {
        controller.replaceWith(
          item,
          cafeteriaName: cafeteriaName,
          restaurantName: restaurantName,
        );
      }
      return;
    }
    controller.add(
      item,
      cafeteriaName: cafeteriaName,
      restaurantName: restaurantName,
    );
  }

  String _restaurantName(String restaurantId) {
    final restaurants = ref.read(restaurantsProvider).value ?? const [];
    for (final restaurant in restaurants) {
      if (restaurant.id == restaurantId) return restaurant.name;
    }
    return 'this restaurant';
  }

  @override
  void dispose() {
    _search.removeListener(_onSearch);
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final restaurant = ref.watch(restaurantProvider(widget.restaurantId));
    final menu = ref.watch(restaurantMenuProvider(widget.restaurantId));
    final cart = ref.watch(cartProvider);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return restaurant.when(
      skipLoadingOnReload: true,
      loading: () => const Scaffold(body: LoadingView()),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          message: friendlyDataError(error),
          onRetry: () => ref.invalidate(restaurantProvider(widget.restaurantId)),
        ),
      ),
      data: (place) {
        if (place == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyView(
              icon: Icons.storefront_outlined,
              title: 'Restaurant not found',
              message: 'It may have been removed.',
            ),
          );
        }
        final hall = ref.watch(cafeteriaProvider(place.cafeteriaId)).value;
        final items = menu.value ?? const [];
        final visible = filterMenu(
          items,
          query: _search.text,
          category: _category,
        );
        final categories = [
          for (final category in MenuCategories.ordered)
            if (items.any((item) => item.category == category)) category,
        ];

        return Scaffold(
          bottomNavigationBar: cart.isEmpty
              ? null
              : CartBar(
                  count: cart.itemCount,
                  total: cart.total,
                  onOpen: () => showCartSheet(context),
                ),
          body: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(restaurantMenuProvider(widget.restaurantId));
              await ref.read(restaurantMenuProvider(widget.restaurantId).future);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverAppBar(
                  pinned: true,
                  expandedHeight: 200,
                  title: Text(place.name),
                  flexibleSpace: FlexibleSpaceBar(
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        Hero(
                          tag: 'restaurant-${place.id}',
                          child: FoodImage(url: place.imageUrl),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                scheme.scrim.withValues(alpha: 0.05),
                                scheme.scrim.withValues(alpha: 0.45),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(hall?.name ?? 'Cafeteria', style: text.titleMedium),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          place.description,
                          style: text.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          controller: _search,
                          label: 'Search the menu',
                          prefixIcon: Icons.search_rounded,
                          textInputAction: TextInputAction.search,
                          onFieldSubmitted: (_) => setState(() {}),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SizedBox(
                          height: 44,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: categories.length + 1,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: AppSpacing.sm),
                            itemBuilder: (context, index) {
                              final category = index == 0 ? null : categories[index - 1];
                              final selected = _category == category;
                              return ChoiceChip(
                                label: Text(category ?? 'All'),
                                selected: selected,
                                onSelected: (_) => setState(() => _category = category),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (menu.isLoading && items.isEmpty)
                  const SliverFillRemaining(child: LoadingView())
                else if (menu.hasError && items.isEmpty)
                  SliverFillRemaining(
                    child: ErrorView(
                      message: friendlyDataError(menu.error ?? 'error'),
                      onRetry: () => ref.invalidate(restaurantMenuProvider(widget.restaurantId)),
                    ),
                  )
                else if (visible.isEmpty)
                  const SliverFillRemaining(
                    child: EmptyView(
                      icon: Icons.search_off_rounded,
                      title: 'No dishes match',
                      message: 'Try another category or a shorter search.',
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    sliver: SliverList.separated(
                      itemCount: visible.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final item = visible[index];
                        return MenuItemCard(
                          item: item,
                          quantityInCart: cart.quantityOf(item.id),
                          onAdd: item.isAvailable
                              ? () => _addItem(item, hall?.name ?? 'Cafeteria')
                              : null,
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
