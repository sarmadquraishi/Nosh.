import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/async_view.dart';
import '../../../models/app_user.dart';
import '../../../models/restaurant.dart';
import '../../../models/user_role.dart';
import '../../../providers/catalog_provider.dart';

class UsersAdminScreen extends ConsumerWidget {
  const UsersAdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users = ref.watch(usersProvider);
    final restaurants = ref.watch(restaurantsProvider).value ?? const [];
    final names = {for (final restaurant in restaurants) restaurant.id: restaurant.name};
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return AsyncView(
      value: users,
      onRetry: () => ref.invalidate(usersProvider),
      isEmpty: (list) => list.isEmpty,
      emptyIcon: Icons.people_outline,
      emptyTitle: 'No users',
      emptyMessage: 'Accounts appear here after someone registers or you add staff in Firebase.',
      data: (list) {
        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final person = list[index];
            final place = person.restaurantId == null
                ? person.role.label
                : '${person.role.label} · ${names[person.restaurantId] ?? person.restaurantId}';
            return ListTile(
              title: Text(person.name),
              subtitle: Text(
                '${person.email}\n$place',
                style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
              isThreeLine: true,
              trailing: IconButton(
                tooltip: 'Edit role',
                onPressed: () => _edit(context, ref, person, restaurants),
                icon: const Icon(Icons.manage_accounts_outlined),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    AppUser person,
    List<Restaurant> restaurants,
  ) async {
    final saved = await showModalBottomSheet<({UserRole role, String? restaurantId})>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _RoleEditor(person: person, restaurants: restaurants),
    );
    if (saved == null) return;
    if ((saved.role == UserRole.kitchen || saved.role == UserRole.owner) &&
        (saved.restaurantId == null || saved.restaurantId!.isEmpty)) {
      if (context.mounted) {
        AppSnack.show(context, 'Kitchen and owner accounts need a restaurant.');
      }
      return;
    }
    try {
      await ref.read(userServiceProvider).assignRole(
            uid: person.id,
            role: saved.role,
            restaurantId: saved.restaurantId,
          );
      if (context.mounted) AppSnack.show(context, 'Role updated.');
    } catch (_) {
      if (context.mounted) AppSnack.show(context, 'Could not update that user.');
    }
  }
}

class _RoleEditor extends StatefulWidget {
  const _RoleEditor({required this.person, required this.restaurants});

  final AppUser person;
  final List<Restaurant> restaurants;

  @override
  State<_RoleEditor> createState() => _RoleEditorState();
}

class _RoleEditorState extends State<_RoleEditor> {
  late UserRole _role;
  late String? _restaurantId;

  @override
  void initState() {
    super.initState();
    _role = widget.person.role;
    _restaurantId = widget.person.restaurantId;
  }

  @override
  Widget build(BuildContext context) {
    final needsRestaurant = _role == UserRole.kitchen || _role == UserRole.owner;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.lg + bottom),
      child: ListView(
        shrinkWrap: true,
        children: [
          Text(widget.person.name, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<UserRole>(
            initialValue: _role,
            decoration: const InputDecoration(labelText: 'Role'),
            items: [
              for (final role in UserRole.values)
                DropdownMenuItem(value: role, child: Text(role.label)),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _role = value);
            },
          ),
          if (needsRestaurant) ...[
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: widget.restaurants.any((item) => item.id == _restaurantId)
                  ? _restaurantId
                  : null,
              decoration: const InputDecoration(labelText: 'Restaurant'),
              items: [
                for (final restaurant in widget.restaurants)
                  DropdownMenuItem(value: restaurant.id, child: Text(restaurant.name)),
              ],
              onChanged: (value) => setState(() => _restaurantId = value),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Save role',
            onPressed: () => Navigator.pop(
              context,
              (role: _role, restaurantId: needsRestaurant ? _restaurantId : null),
            ),
          ),
        ],
      ),
    );
  }
}
