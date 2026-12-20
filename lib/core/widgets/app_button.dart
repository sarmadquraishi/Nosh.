import 'package:flutter/material.dart';

import '../constants/app_constants.dart';

enum AppButtonVariant { filled, outlined, text }

/// Primary action button with a built-in loading state.
class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.variant = AppButtonVariant.filled,
    this.icon,
    this.expand = true,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null && !loading;
    final child = loading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: variant == AppButtonVariant.filled
                  ? scheme.onPrimary
                  : scheme.primary,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );

    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(
        expand && variant != AppButtonVariant.text
            ? const Size(0, AppSpacing.buttonHeight)
            : const Size(64, 48),
      ),
    );
    final button = switch (variant) {
      AppButtonVariant.filled => FilledButton(
          style: style,
          onPressed: enabled ? onPressed : null,
          child: child,
        ),
      AppButtonVariant.outlined => OutlinedButton(
          style: style,
          onPressed: enabled ? onPressed : null,
          child: child,
        ),
      AppButtonVariant.text => TextButton(
          style: style,
          onPressed: enabled ? onPressed : null,
          child: child,
        ),
    };

    if (!expand || variant == AppButtonVariant.text) return button;
    return SizedBox(width: double.infinity, child: button);
  }
}
