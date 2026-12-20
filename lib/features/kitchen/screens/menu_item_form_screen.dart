import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/menu_categories.dart';
import '../../../core/utils/menu_fields.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/food_image.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../models/menu_item.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/catalog_provider.dart';

class MenuItemFormScreen extends ConsumerStatefulWidget {
  const MenuItemFormScreen({this.itemId, super.key});

  final String? itemId;

  @override
  ConsumerState<MenuItemFormScreen> createState() => _MenuItemFormScreenState();
}

class _MenuItemFormScreenState extends ConsumerState<MenuItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _image = TextEditingController();
  final _category = TextEditingController();
  bool _veg = false;
  bool _available = true;
  bool _seeded = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _image.dispose();
    _category.dispose();
    super.dispose();
  }

  void _seed(MenuItem? item) {
    if (_seeded) return;
    _seeded = true;
    _name.text = item?.name ?? '';
    _description.text = item?.description ?? '';
    _price.text = item == null ? '' : '${item.price}';
    _image.text = item?.imageUrl ?? '';
    _category.text = item?.category ?? MenuCategories.ordered.first;
    _veg = item?.isVeg ?? false;
    _available = item?.isAvailable ?? true;
  }

  Future<void> _save(MenuItem? existing, String restaurantId, String cafeteriaId) async {
    if (!(_formKey.currentState?.validate() ?? false) || _saving) return;
    final price = parseMenuPrice(_price.text);
    final image = menuImageFromField(_image.text);
    if (price == null || image == null) {
      AppSnack.show(context, 'Check the price and the image link.');
      return;
    }
    final category = _category.text.trim();
    if (category.isEmpty) {
      AppSnack.show(context, 'Enter a category.');
      return;
    }
    setState(() => _saving = true);
    final draft = MenuItem(
      id: existing?.id ?? '',
      cafeteriaId: existing?.cafeteriaId ?? cafeteriaId,
      restaurantId: existing?.restaurantId ?? restaurantId,
      name: _name.text.trim(),
      description: _description.text.trim(),
      category: category,
      price: price,
      isVeg: _veg,
      isAvailable: _available,
      imageUrl: image.imageUrl,
    );
    try {
      if (existing == null) {
        await ref.read(menuServiceProvider).create(draft);
      } else {
        await ref.read(menuServiceProvider).updateItem(draft);
      }
      if (mounted) context.pop();
    } catch (error) {
      if (mounted) AppSnack.show(context, friendlyDataError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final restaurantId = user?.restaurantId;
    if (restaurantId == null) {
      return const EmptyView(
        icon: Icons.storefront_outlined,
        title: 'No restaurant assigned',
        message: 'An admin has to set restaurantId on this account.',
      );
    }
    final restaurant = ref.watch(restaurantProvider(restaurantId));
    final menu = ref.watch(restaurantMenuProvider(restaurantId));
    return restaurant.when(
      loading: () => const LoadingView(),
      error: (error, _) => ErrorView(message: friendlyDataError(error)),
      data: (place) {
        if (place == null) {
          return const EmptyView(
            icon: Icons.storefront_outlined,
            title: 'Restaurant not found',
            message: 'This account is not tied to a restaurant.',
          );
        }
        MenuItem? existing;
        if (widget.itemId != null) {
          final items = menu.value ?? const <MenuItem>[];
          for (final item in items) {
            if (item.id == widget.itemId) existing = item;
          }
          if (menu.isLoading && existing == null) return const LoadingView();
          if (existing == null && menu.hasValue) {
            return const EmptyView(
              icon: Icons.fastfood_outlined,
              title: 'Dish not found',
              message: 'It may have been deleted.',
            );
          }
        }
        _seed(existing);
        final suggestions = {
          ...MenuCategories.ordered,
          for (final item in menu.value ?? const <MenuItem>[]) item.category,
        };
        final preview = menuImageFromField(_image.text);
        final text = Theme.of(context).textTheme;
        return Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              Text(existing == null ? 'New dish' : 'Edit dish', style: text.headlineSmall),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${place.name} · ${place.cafeteriaId}',
                style: text.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                controller: _name,
                label: 'Name',
                validator: (value) => (value ?? '').trim().isEmpty ? 'Enter a name.' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(controller: _description, label: 'Description', maxLines: 3),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _price,
                label: 'Price (Rs)',
                keyboardType: TextInputType.number,
                validator: (value) => parseMenuPrice(value ?? '') == null
                    ? 'Enter a whole price in rupees.'
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _category,
                label: 'Category',
                validator: (value) => (value ?? '').trim().isEmpty ? 'Enter a category.' : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final category in suggestions)
                    ActionChip(
                      label: Text(category),
                      onPressed: () => setState(() => _category.text = category),
                    ),
                ],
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
              AppTextField(
                controller: _image,
                label: 'Image URL',
                validator: (value) => validateHttpsImageUrl(value ?? ''),
                onFieldSubmitted: (_) => setState(() {}),
              ),
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.radius),
                child: SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: preview == null || preview.imageUrl.isEmpty
                      ? const FoodPlaceholder()
                      : FoodImage(url: preview.imageUrl),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Save',
                loading: _saving,
                onPressed: () => _save(existing, place.id, place.cafeteriaId),
              ),
            ],
          ),
        );
      },
    );
  }
}
