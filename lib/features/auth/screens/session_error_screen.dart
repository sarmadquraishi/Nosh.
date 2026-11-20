import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/error_view.dart';
import '../../../providers/auth_provider.dart';

class SessionErrorScreen extends ConsumerWidget {
  const SessionErrorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final error = ref.watch(sessionProvider).error;
    return Scaffold(
      body: SafeArea(
        child: ErrorView(
          message: error == null
              ? 'We could not load your profile.'
              : 'We could not load your profile. Check your connection.',
          onRetry: () => ref.invalidate(sessionProvider),
        ),
      ),
    );
  }
}
