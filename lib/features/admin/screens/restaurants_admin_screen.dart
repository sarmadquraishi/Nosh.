import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/async_view.dart';
import '../../../models/app_user.dart';
import '../../../models/cafeteria.dart';
import '../../../models/restaurant.dart';
import '../../../models/user_role.dart';
import '../../../providers/catalog_provider.dart';

class RestaurantsAdminScreen extends ConsumerWidget {
  const RestaurantsAdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurants = ref.watch(restaurantsProvider);
    final cafeterias = ref.watch(cafeteriasProvider).value ?? const [];
    final users = ref.watch(usersProvider).value ?? const [];
    final halls = {for (final hall in cafeterias) hall.id: hall.name};
    final owners = {for (final user in users) user.id: user.name};
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: cafeterias.isEmpty
            ? null
            : () => _edit(context, ref, cafeterias, users, null),
        icon: const Icon(Icons.add),
        label: const Text('Add restaurant'),
      ),
      body: AsyncView(
        value: restaurants,
        onRetry: () => ref.invalidate(restaurantsProvider),
        isEmpty: (list) => list.isEmpty,
        emptyIcon: Icons.restaurant_outlined,
        emptyTitle: 'No restaurants',
        emptyMessage: 'Add a stall inside a cafeteria.',
        data: (list) {
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 96),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final restaurant = list[index];
              final owner = restaurant.ownerId.isEmpty
                  ? 'No owner'
                  : (owners[restaurant.ownerId] ?? restaurant.ownerId);
              return ListTile(
                title: Text(restaurant.name),
                subtitle: Text(
                  '${halls[restaurant.cafeteriaId] ?? 'Cafeteria'} · ${formatClockMinutes(restaurant.openMinutes)} – ${formatClockMinutes(restaurant.closeMinutes)} · $owner',
                ),
                trailing: IconButton(
                  tooltip: 'Edit',
                  onPressed: () => _edit(context, ref, cafeterias, users, restaurant),
                  icon: const Icon(Icons.edit_outlined),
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
    List<Cafeteria> cafeterias,
    List<AppUser> users,
    Restaurant? restaurant,
  ) async {
    final saved = await showModalBottomSheet<Restaurant>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _RestaurantEditor(
        cafeterias: cafeterias,
        owners: [
          for (final user in users)
            if (user.role == UserRole.owner) user,
        ],
        initial: restaurant,
      ),
    );
    if (saved == null) return;
    try {
      if (restaurant == null) {
        await ref.read(restaurantServiceProvider).create(saved);
      } else {
        await ref.read(restaurantServiceProvider).save(saved);
      }
      if (context.mounted) AppSnack.show(context, 'Restaurant saved.');
    } catch (_) {
      if (context.mounted) AppSnack.show(context, 'Could not save that restaurant.');
    }
  }
}

class _RestaurantEditor extends StatefulWidget {
  const _RestaurantEditor({
    required this.cafeterias,
    required this.owners,
    this.initial,
  });

  final List<Cafeteria> cafeterias;
  final List<AppUser> owners;
  final Restaurant? initial;

  @override
  State<_RestaurantEditor> createState() => _RestaurantEditorState();
}

class _RestaurantEditorState extends State<_RestaurantEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _image;
  late final TextEditingController _prep;
  late String _cafeteriaId;
  late String _ownerId;
  late TimeOfDay _open;
  late TimeOfDay _close;
  late bool _isOpen;

  @override
  void initState() {
    super.initState();
    final item = widget.initial;
    _name = TextEditingController(text: item?.name ?? '');
    _description = TextEditingController(text: item?.description ?? '');
    _image = TextEditingController(text: item?.imageUrl ?? '');
    _prep = TextEditingController(text: '${item?.avgPrepMinutes ?? 3}');
    _cafeteriaId = item?.cafeteriaId ?? widget.cafeterias.first.id;
    final knownOwners = {for (final owner in widget.owners) owner.id};
    final initialOwner = item?.ownerId ?? '';
    _ownerId = knownOwners.contains(initialOwner) ? initialOwner : '';
    _open = _fromMinutes(item?.openMinutes ?? 8 * 60);
    _close = _fromMinutes(item?.closeMinutes ?? 21 * 60);
    _isOpen = item?.isOpen ?? true;
  }

  TimeOfDay _fromMinutes(int minutes) => TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);

  int _toMinutes(TimeOfDay time) => time.hour * 60 + time.minute;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _image.dispose();
    _prep.dispose();
    super.dispose();
  }

  Future<void> _pick(bool open) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: open ? _open : _close,
    );
    if (picked == null) return;
    setState(() {
      if (open) {
        _open = picked;
      } else {
        _close = picked;
      }
    });
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final open = _toMinutes(_open);
    final close = _toMinutes(_close);
    if (close <= open) {
      AppSnack.show(context, 'Closing time has to be after opening time.');
      return;
    }
    final prep = int.tryParse(_prep.text.trim()) ?? 3;
    Navigator.pop(
      context,
      Restaurant(
        id: widget.initial?.id ?? '',
        cafeteriaId: _cafeteriaId,
        name: _name.text.trim(),
        description: _description.text.trim(),
        imageUrl: _image.text.trim(),
        isOpen: _isOpen,
        openMinutes: open,
        closeMinutes: close,
        avgPrepMinutes: prep <= 0 ? 3 : prep,
        ownerId: _ownerId,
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
              widget.initial == null ? 'New restaurant' : 'Edit restaurant',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _cafeteriaId,
              decoration: const InputDecoration(labelText: 'Cafeteria'),
              items: [
                for (final hall in widget.cafeterias)
                  DropdownMenuItem(value: hall.id, child: Text(hall.name)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _cafeteriaId = value);
              },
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
            AppTextField(controller: _image, label: 'Image URL'),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _prep,
              label: 'Average prep minutes',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _ownerId,
              decoration: const InputDecoration(labelText: 'Owner'),
              items: [
                const DropdownMenuItem(value: '', child: Text('Unassigned')),
                for (final owner in widget.owners)
                  DropdownMenuItem(value: owner.id, child: Text(owner.name)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _ownerId = value);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Opens'),
              trailing: Text(_open.format(context)),
              onTap: () => _pick(true),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Closes'),
              trailing: Text(_close.format(context)),
              onTap: () => _pick(false),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Open for orders'),
              value: _isOpen,
              onChanged: (value) => setState(() => _isOpen = value),
            ),
            AppButton(label: 'Save', onPressed: _save),
          ],
        ),
      ),
    );
  }
}
