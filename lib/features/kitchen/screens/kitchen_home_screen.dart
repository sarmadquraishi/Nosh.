import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/app_button.dart';
import '../../../providers/auth_provider.dart';

class KitchenHomeScreen extends ConsumerWidget {
  const KitchenHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kitchen'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => ref.read(authServiceProvider).signOut(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hello, ${user?.firstName ?? 'chef'}', style: text.headlineMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              user?.cafeteriaId == null
                  ? 'This kitchen account has no cafeteria yet. Add cafeteriaId on the user document.'
                  : 'The live board for this cafeteria arrives next.',
              style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const Spacer(),
            AppButton(
              label: 'Sign out',
              variant: AppButtonVariant.outlined,
              onPressed: () => ref.read(authServiceProvider).signOut(),
            ),
          ],
        ),
      ),
    );
  }
}
