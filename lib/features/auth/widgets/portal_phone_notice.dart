import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/empty_view.dart';

/// Shown when a staff role opens the mobile build. The portals are web apps.
class PortalPhoneNotice extends StatelessWidget {
  const PortalPhoneNotice({this.onScan, super.key});

  final VoidCallback? onScan;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const EmptyView(
            icon: Icons.computer_rounded,
            title: 'Open the web portal',
            message:
                'Restaurant staff, owners, and campus admins use CafeQ in a browser. Sign in at the portal on a computer.',
          ),
          if (onScan != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Open the scanner',
              icon: Icons.qr_code_scanner_rounded,
              onPressed: onScan,
            ),
          ],
        ],
      ),
    );
  }
}
