import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/menu_categories.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../models/menu_item.dart';
import '../../../providers/catalog_provider.dart';

class MenuAdminScreen extends ConsumerStatefulWidget {
  const MenuAdminScreen({super.key});

  @override
  ConsumerState<MenuAdminScreen> createState() => _MenuAdminScreenState();
}

class _MenuAdminScreenState extends ConsumerState<MenuAdminScreen> {
  String? _cafeteriaId;

  Future<void> _edit(MenuItem? item) async {
    final restaurants = ref.read(restaurantsProvider).value ?? const [];
    if (restaurants.isEmpty) {
      AppSnack.show(context, 'Add a cafeteria and a restaurant before adding dishes.');
      return;
    }
    final saved = await showModalBottomSheet<MenuItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _MenuEditor(
        restaurants: [
          for (final restaurant in restaurants)
            (id: restaurant.id, name: restaurant.name, cafeteriaId: restaurant.cafeteriaId),
        ],
        initial: item,
        fallbackRestaurantId: item?.restaurantId ?? restaurants.first.id,
      ),
    );
    if (saved == null) return;
    try {
      if (item == null) {
        await ref.read(menuServiceProvider).create(saved);
      } else {
        await ref.read(menuServiceProvider).updateItem(saved);
      }
      if (mounted) AppSnack.show(context, 'Menu saved.');
    } catch (_) {
      if (mounted) AppSnack.show(context, 'Could not save that dish.');
    }
  }

  Future<void> _delete(MenuItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this dish?'),
        content: Text(item.name),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(menuServiceProvider).deleteItem(item.id);
    } catch (_) {
      if (mounted) AppSnack.show(context, 'Could not remove that dish.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final menu = ref.watch(allMenuProvider);
    final cafeterias = ref.watch(cafeteriasProvider).value ?? const [];
    final restaurants = ref.watch(restaurantsProvider).value ?? const [];
    final names = {for (final cafe in cafeterias) cafe.id: cafe.name};
    final restaurantNames = {for (final restaurant in restaurants) restaurant.id: restaurant.name};
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(null),
        icon: const Icon(Icons.add),
        label: const Text('Add dish'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
            child: DropdownButtonFormField<String?>(
              initialValue: _cafeteriaId,
              decoration: const InputDecoration(labelText: 'Cafeteria'),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('All cafeterias')),
                for (final cafeteria in cafeterias)
                  DropdownMenuItem(value: cafeteria.id, child: Text(cafeteria.name)),
              ],
              onChanged: (value) => setState(() => _cafeteriaId = value),
            ),
          ),
          Expanded(
            child: AsyncView(
              value: menu,
              onRetry: () => ref.invalidate(allMenuProvider),
              isEmpty: (items) => items.isEmpty,
              emptyTitle: 'No dishes yet',
              emptyMessage: 'Add the first dish for a cafeteria.',
              data: (items) {
                final visible = [
                  for (final item in items)
                    if (_cafeteriaId == null || item.cafeteriaId == _cafeteriaId) item,
                ]..sort((a, b) => a.name.compareTo(b.name));
                if (visible.isEmpty) {
                  return const EmptyView(
                    icon: Icons.restaurant_menu_outlined,
                    title: 'Nothing in this filter',
                    message: 'Try another cafeteria or add a dish.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 96),
                  itemCount: visible.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final item = visible[index];
                    return ListTile(
                      title: Text(item.name),
                      subtitle: Text(
                        '${restaurantNames[item.restaurantId] ?? 'Restaurant'} · ${names[item.cafeteriaId] ?? 'Cafeteria'} · ${item.category} · ${formatRupees(item.price)}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: item.isAvailable,
                            onChanged: (value) {
                              ref.read(menuServiceProvider).updateItem(item.copyWith(isAvailable: value));
                            },
                          ),
                          IconButton(
                            tooltip: 'Edit',
                            onPressed: () => _edit(item),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'Remove',
                            onPressed: () => _delete(item),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuEditor extends StatefulWidget {
  const _MenuEditor({
    required this.restaurants,
    required this.fallbackRestaurantId,
    this.initial,
  });

  final List<({String id, String name, String cafeteriaId})> restaurants;
  final String fallbackRestaurantId;
  final MenuItem? initial;

  @override
  State<_MenuEditor> createState() => _MenuEditorState();
}

class _MenuEditorState extends State<_MenuEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _image;
  late String _restaurantId;
  late String _category;
  late bool _veg;
  late bool _available;

  @override
  void initState() {
    super.initState();
    final item = widget.initial;
    _name = TextEditingController(text: item?.name ?? '');
    _description = TextEditingController(text: item?.description ?? '');
    _price = TextEditingController(text: item == null ? '' : '${item.price}');
    _image = TextEditingController(text: item?.imageUrl ?? '');
    _restaurantId = item?.restaurantId ?? widget.fallbackRestaurantId;
    _category = item?.category ?? MenuCategories.ordered.first;
    _veg = item?.isVeg ?? false;
    _available = item?.isAvailable ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _image.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final price = int.tryParse(_price.text.trim()) ?? 0;
    final restaurant = widget.restaurants.firstWhere(
      (entry) => entry.id == _restaurantId,
      orElse: () => widget.restaurants.first,
    );
    final draft = MenuItem(
      id: widget.initial?.id ?? '',
      cafeteriaId: restaurant.cafeteriaId,
      restaurantId: restaurant.id,
      name: _name.text.trim(),
      description: _description.text.trim(),
      category: _category,
      price: price,
      isVeg: _veg,
      isAvailable: _available,
      imageUrl: _image.text.trim(),
    );
    Navigator.pop(context, draft);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.lg + bottom),
      child: Form(
        key: _formKey,
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(widget.initial == null ? 'New dish' : 'Edit dish', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _restaurantId,
              decoration: const InputDecoration(labelText: 'Restaurant'),
              items: [
                for (final restaurant in widget.restaurants)
                  DropdownMenuItem(value: restaurant.id, child: Text(restaurant.name)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _restaurantId = value);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _name, label: 'Name', validator: (value) {
              if ((value ?? '').trim().length < 2) return 'Enter a name.';
              return null;
            }),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _description, label: 'Description', maxLines: 2),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: MenuCategories.ordered.contains(_category) ? _category : MenuCategories.ordered.first,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final category in MenuCategories.ordered)
                  DropdownMenuItem(value: category, child: Text(category)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _category = value);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _price,
              label: 'Price in Rs',
              keyboardType: TextInputType.number,
              validator: (value) {
                final price = int.tryParse((value ?? '').trim());
                if (price == null || price <= 0) return 'Enter a price in rupees.';
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _image, label: 'Image URL'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Vegetarian'),
              value: _veg,
              onChanged: (value) => setState(() => _veg = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Available'),
              value: _available,
              onChanged: (value) => setState(() => _available = value),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(label: 'Save', onPressed: _save),
          ],
        ),
      ),
    );
  }
}
