import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/app_button.dart';
import '../../../features/student/widgets/debug_seed_menu.dart';
import '../../../providers/auth_provider.dart';

class AdminHomeScreen extends ConsumerWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin'),
        actions: [
          const DebugSeedMenu(),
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
            Text('Hello, ${user?.firstName ?? 'admin'}', style: text.headlineMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Dashboard, menus, and cafeterias arrive with the admin tools.',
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
