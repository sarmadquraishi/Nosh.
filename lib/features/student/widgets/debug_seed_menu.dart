import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_snackbar.dart';
import '../../../providers/catalog_provider.dart';

/// Overflow menu that only exists in debug builds.
class DebugSeedMenu extends ConsumerStatefulWidget {
  const DebugSeedMenu({super.key});

  @override
  ConsumerState<DebugSeedMenu> createState() => _DebugSeedMenuState();
}

class _DebugSeedMenuState extends ConsumerState<DebugSeedMenu> {
  bool _seeding = false;

  Future<void> _seed() async {
    if (_seeding) return;
    setState(() => _seeding = true);
    try {
      await ref.read(seedServiceProvider).seedDemo();
      if (mounted) {
        AppSnack.show(context, 'Demo cafeterias and menus are ready.');
      }
    } catch (_) {
      if (mounted) {
        AppSnack.show(
          context,
          'Could not seed. Sign in as admin, or deploy rules that allow the write.',
        );
      }
    } finally {
      if (mounted) setState(() => _seeding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();
    return PopupMenuButton<String>(
      tooltip: 'Debug',
      enabled: !_seeding,
      onSelected: (value) {
        if (value == 'seed') _seed();
      },
      itemBuilder: (context) => const [
        PopupMenuItem(value: 'seed', child: Text('Seed demo data')),
      ],
    );
  }
}
