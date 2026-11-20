import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/app_button.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Icon(Icons.restaurant_rounded, size: 48, color: scheme.primary),
              const SizedBox(height: AppSpacing.md),
              Text(AppStrings.appName, style: text.headlineLarge),
              const SizedBox(height: AppSpacing.sm),
              Text(
                AppStrings.tagline,
                style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Create a student account',
                onPressed: () => context.go('/register'),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Forgot password',
                variant: AppButtonVariant.text,
                onPressed: () => context.go('/forgot-password'),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
