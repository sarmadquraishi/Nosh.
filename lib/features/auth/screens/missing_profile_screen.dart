import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/empty_view.dart';

class MissingProfileScreen extends StatelessWidget {
  const MissingProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: EmptyView(
            icon: Icons.badge_outlined,
            title: 'Profile not found',
            message:
                'This sign-in has no CafeQ profile yet. Kitchen and admin accounts are created by staff.',
          ),
        ),
      ),
    );
  }
}
