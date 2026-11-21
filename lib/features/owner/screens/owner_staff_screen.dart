import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/catalog_provider.dart';

class OwnerStaffScreen extends ConsumerWidget {
  const OwnerStaffScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurantId = ref.watch(currentUserProvider)?.restaurantId;
    if (restaurantId == null) {
      return const EmptyView(
        icon: Icons.groups_outlined,
        title: 'No restaurant assigned',
        message: 'Kitchen staff appear after an admin assigns this account.',
      );
    }
    final staff = ref.watch(kitchenStaffProvider(restaurantId));
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return AsyncView(
      value: staff,
      onRetry: () => ref.invalidate(kitchenStaffProvider(restaurantId)),
      isEmpty: (list) => list.isEmpty,
      emptyIcon: Icons.groups_outlined,
      emptyTitle: 'No kitchen staff',
      emptyMessage:
          'Create a kitchen user in Firebase Authentication, then ask an admin to set role kitchen and this restaurantId.',
      data: (list) {
        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final person = list[index];
            return ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: Text(person.name),
              subtitle: Text(
                person.email,
                style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
              trailing: Text(person.role.label, style: text.labelLarge),
            );
          },
        );
      },
    );
  }
}
