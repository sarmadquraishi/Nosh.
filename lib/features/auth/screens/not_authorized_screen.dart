import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../providers/auth_provider.dart';

class NotAuthorizedScreen extends ConsumerWidget {
  const NotAuthorizedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = ref.watch(currentUserProvider)?.role.homePath;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const EmptyView(
                icon: Icons.lock_outline_rounded,
                title: 'Not authorized',
                message: 'Your account cannot open this part of CafeQ.',
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Go to my home',
                onPressed: home == null ? null : () => context.go(home),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Sign out',
                variant: AppButtonVariant.outlined,
                onPressed: () => ref.read(authServiceProvider).signOut(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
