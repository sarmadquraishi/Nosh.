import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/menu_categories.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/menu_fields.dart';
import '../../../core/utils/menu_filters.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/food_image.dart';
import '../../../models/menu_item.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/catalog_provider.dart';

class RestaurantMenuPage extends ConsumerStatefulWidget {
  const RestaurantMenuPage({required this.basePath, super.key});

  /// `/kitchen/menu` or `/owner/menu`. New and edit routes hang off this path.
  final String basePath;

  @override
  ConsumerState<RestaurantMenuPage> createState() => _RestaurantMenuPageState();
}

class _RestaurantMenuPageState extends ConsumerState<RestaurantMenuPage> {
  final _search = TextEditingController();
  String? _category;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _setPrice(MenuItem item, String raw) async {
    final price = parseMenuPrice(raw);
    if (price == null) {
      AppSnack.show(context, 'Enter a whole price in rupees.');
      return;
    }
    if (price == item.price) return;
    try {
      await ref.read(menuServiceProvider).updateItem(item.copyWith(price: price));
    } catch (error) {
      if (mounted) AppSnack.show(context, friendlyDataError(error));
    }
  }

  Future<void> _setAvailable(MenuItem item, bool available) async {
    try {
      await ref.read(menuServiceProvider).updateItem(item.copyWith(isAvailable: available));
    } catch (error) {
      if (mounted) AppSnack.show(context, friendlyDataError(error));
    }
  }

  Future<void> _hide(MenuItem item) async {
    final hide = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item.isAvailable ? 'Hide this dish?' : 'Show this dish?'),
        content: Text(
          item.isAvailable
              ? 'Students will not see it. Orders already placed keep their copy.'
              : 'Students will see it on the menu again.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(item.isAvailable ? 'Hide' : 'Show'),
          ),
        ],
      ),
    );
    if (hide == true) await _setAvailable(item, !item.isAvailable);
  }

  Future<void> _delete(MenuItem item) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this dish?'),
        content: const Text('Hiding keeps it for later. Deleting removes it from the menu.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, 'cancel'), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, 'hide'), child: const Text('Hide')),
          FilledButton(onPressed: () => Navigator.pop(context, 'delete'), child: const Text('Delete')),
        ],
      ),
    );
    if (!mounted || choice == null || choice == 'cancel') return;
    if (choice == 'hide') {
      await _setAvailable(item, false);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete permanently?'),
        content: Text('${item.name} will leave the menu. Past orders are not changed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(menuServiceProvider).deleteItem(item.id);
    } catch (error) {
      if (mounted) AppSnack.show(context, friendlyDataError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final restaurantId = ref.watch(currentUserProvider)?.restaurantId;
    if (restaurantId == null) {
      return const EmptyView(
        icon: Icons.restaurant_menu_outlined,
        title: 'No restaurant assigned',
        message: 'Menu editing opens after an admin assigns this account.',
      );
    }
    final menu = ref.watch(restaurantMenuProvider(restaurantId));
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
          child: Column(
            children: [
              AppTextField(
                controller: _search,
                label: 'Search the menu',
                prefixIcon: Icons.search_rounded,
                onFieldSubmitted: (_) => setState(() {}),
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                height: 44,
                child: menu.maybeWhen(
                  data: (items) {
                    final categories = [
                      for (final category in MenuCategories.ordered)
                        if (items.any((item) => item.category == category)) category,
                    ];
                    return ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: ChoiceChip(
                            label: const Text('All'),
                            selected: _category == null,
                            onSelected: (_) => setState(() => _category = null),
                          ),
                        ),
                        for (final category in categories)
                          Padding(
                            padding: const EdgeInsets.only(right: AppSpacing.sm),
                            child: ChoiceChip(
                              label: Text(category),
                              selected: _category == category,
                              onSelected: (_) => setState(() => _category = category),
                            ),
                          ),
                      ],
                    );
                  },
                  orElse: () => const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: AsyncView(
            value: menu,
            onRetry: () => ref.invalidate(restaurantMenuProvider(restaurantId)),
            data: (items) {
              final visible = filterMenu(items, query: _search.text, category: _category);
              if (visible.isEmpty && items.isEmpty) {
                return EmptyView(
                  icon: Icons.restaurant_menu_outlined,
                  title: 'No dishes yet',
                  message: 'Add the first dish for this restaurant.',
                  actionLabel: 'Add your first item',
                  onAction: () => context.push('${widget.basePath}/new'),
                );
              }
              return Stack(
                children: [
                  GridView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      96,
                    ),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 420,
                      mainAxisExtent: 248,
                      crossAxisSpacing: AppSpacing.md,
                      mainAxisSpacing: AppSpacing.md,
                    ),
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final item = visible[index];
                      return _DishCard(
                        item: item,
                        onPrice: (raw) => _setPrice(item, raw),
                        onAvailable: (value) => _setAvailable(item, value),
                        onEdit: () => context.push('${widget.basePath}/${item.id}'),
                        onHide: () => _hide(item),
                        onDelete: () => _delete(item),
                      );
                    },
                  ),
                  Positioned(
                    right: AppSpacing.lg,
                    bottom: AppSpacing.lg,
                    child: FloatingActionButton.extended(
                      onPressed: () => context.push('${widget.basePath}/new'),
                      icon: const Icon(Icons.add),
                      label: Text(items.isEmpty ? 'Add your first item' : 'Add dish', style: text.labelLarge),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _DishCard extends StatefulWidget {
  const _DishCard({
    required this.item,
    required this.onPrice,
    required this.onAvailable,
    required this.onEdit,
    required this.onHide,
    required this.onDelete,
  });

  final MenuItem item;
  final ValueChanged<String> onPrice;
  final ValueChanged<bool> onAvailable;
  final VoidCallback onEdit;
  final VoidCallback onHide;
  final VoidCallback onDelete;

  @override
  State<_DishCard> createState() => _DishCardState();
}

class _DishCardState extends State<_DishCard> {
  late final TextEditingController _price;

  @override
  void initState() {
    super.initState();
    _price = TextEditingController(text: '${widget.item.price}');
  }

  @override
  void didUpdateWidget(covariant _DishCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.price != widget.item.price && _price.text != '${widget.item.price}') {
      _price.text = '${widget.item.price}';
    }
  }

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  child: SizedBox(width: 72, height: 72, child: FoodImage(url: item.imageUrl)),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, style: text.titleMedium),
                      Text(
                        '${item.category} · ${item.isVeg ? 'Veg' : 'Non-veg'}',
                        style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      Text(formatRupees(item.price), style: text.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _price,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Price (Rs)', isDense: true),
              onSubmitted: widget.onPrice,
            ),
            Row(
              children: [
                Expanded(
                  child: Text(item.isAvailable ? 'Available' : 'Hidden', style: text.bodyMedium),
                ),
                Switch(value: item.isAvailable, onChanged: widget.onAvailable),
                IconButton(tooltip: 'Edit', onPressed: widget.onEdit, icon: const Icon(Icons.edit_outlined)),
                IconButton(
                  tooltip: item.isAvailable ? 'Hide' : 'Show',
                  onPressed: widget.onHide,
                  icon: Icon(item.isAvailable ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                ),
                IconButton(
                  tooltip: 'Delete',
                  onPressed: widget.onDelete,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
