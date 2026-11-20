import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../models/auth_session.dart';
import '../../../providers/auth_provider.dart';

class MissingProfileScreen extends ConsumerWidget {
  const MissingProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).value;
    final email = switch (session) {
      AuthMissingProfile(:final email) => email,
      _ => '',
    };
    final detail = email.isEmpty
        ? 'This sign-in has no CafeQ profile. Kitchen and admin accounts are created by staff.'
        : '$email has no CafeQ profile. Kitchen and admin accounts are created by staff.';

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Expanded(
                child: EmptyView(
                  icon: Icons.badge_outlined,
                  title: 'Profile not found',
                  message: detail,
                ),
              ),
              AppButton(
                label: 'Sign out',
                onPressed: () => ref.read(authServiceProvider).signOut(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
