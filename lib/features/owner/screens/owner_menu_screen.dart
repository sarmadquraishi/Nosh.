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
import '../../../providers/auth_provider.dart';
import '../../../providers/catalog_provider.dart';

class OwnerMenuScreen extends ConsumerWidget {
  const OwnerMenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final restaurantId = user?.restaurantId;
    if (restaurantId == null) {
      return const EmptyView(
        icon: Icons.restaurant_menu_outlined,
        title: 'No restaurant assigned',
        message: 'Menu editing opens after an admin assigns this account.',
      );
    }
    final menu = ref.watch(restaurantMenuProvider(restaurantId));
    final restaurant = ref.watch(restaurantProvider(restaurantId)).value;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: restaurant == null
            ? null
            : () => _edit(context, ref, restaurantId, restaurant.cafeteriaId, null),
        icon: const Icon(Icons.add),
        label: const Text('Add dish'),
      ),
      body: AsyncView(
        value: menu,
        onRetry: () => ref.invalidate(restaurantMenuProvider(restaurantId)),
        isEmpty: (items) => items.isEmpty,
        emptyTitle: 'No dishes yet',
        emptyMessage: 'Add the first dish for this restaurant.',
        data: (items) {
          final visible = [...items]..sort((a, b) => a.name.compareTo(b.name));
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 96),
            itemCount: visible.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final item = visible[index];
              return ListTile(
                title: Text(item.name),
                subtitle: Text('${item.category} · ${formatRupees(item.price)}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: item.isAvailable,
                      onChanged: (value) {
                        ref.read(menuServiceProvider).updateItem(
                              item.copyWith(isAvailable: value),
                            );
                      },
                    ),
                    IconButton(
                      tooltip: 'Edit',
                      onPressed: restaurant == null
                          ? null
                          : () => _edit(
                                context,
                                ref,
                                restaurantId,
                                restaurant.cafeteriaId,
                                item,
                              ),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Remove',
                      onPressed: () => _delete(context, ref, item),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    String restaurantId,
    String cafeteriaId,
    MenuItem? item,
  ) async {
    final saved = await showModalBottomSheet<MenuItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _OwnerDishEditor(
        restaurantId: restaurantId,
        cafeteriaId: cafeteriaId,
        initial: item,
      ),
    );
    if (saved == null) return;
    try {
      if (item == null) {
        await ref.read(menuServiceProvider).create(saved);
      } else {
        await ref.read(menuServiceProvider).updateItem(saved);
      }
      if (context.mounted) AppSnack.show(context, 'Menu saved.');
    } catch (_) {
      if (context.mounted) AppSnack.show(context, 'Could not save that dish.');
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, MenuItem item) async {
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
      if (context.mounted) AppSnack.show(context, 'Could not remove that dish.');
    }
  }
}

class _OwnerDishEditor extends StatefulWidget {
  const _OwnerDishEditor({
    required this.restaurantId,
    required this.cafeteriaId,
    this.initial,
  });

  final String restaurantId;
  final String cafeteriaId;
  final MenuItem? initial;

  @override
  State<_OwnerDishEditor> createState() => _OwnerDishEditorState();
}

class _OwnerDishEditorState extends State<_OwnerDishEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _image;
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
    final price = int.tryParse(_price.text.trim());
    if (price == null || price < 0) {
      AppSnack.show(context, 'Enter a whole price in rupees.');
      return;
    }
    Navigator.pop(
      context,
      MenuItem(
        id: widget.initial?.id ?? '',
        cafeteriaId: widget.cafeteriaId,
        restaurantId: widget.restaurantId,
        name: _name.text.trim(),
        description: _description.text.trim(),
        category: _category,
        price: price,
        isVeg: _veg,
        isAvailable: _available,
        imageUrl: _image.text.trim(),
      ),
    );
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
            Text(
              widget.initial == null ? 'New dish' : 'Edit dish',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _name,
              label: 'Name',
              validator: (value) => (value ?? '').trim().length < 2 ? 'Enter a name.' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _description, label: 'Description', maxLines: 2),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _price,
              label: 'Price (Rs)',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final category in MenuCategories.ordered)
                  DropdownMenuItem(value: category, child: Text(category)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _category = value);
              },
            ),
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
            AppTextField(controller: _image, label: 'Image URL'),
            const SizedBox(height: AppSpacing.md),
            AppButton(label: 'Save', onPressed: _save),
          ],
        ),
      ),
    );
  }
}
