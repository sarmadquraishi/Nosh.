import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utils/kitchen_lanes.dart';
import '../../../core/utils/order_codes.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../features/auth/widgets/portal_phone_notice.dart';
import '../../../models/cafe_order.dart';
import '../../../models/user_role.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/catalog_provider.dart';
import '../../../providers/order_provider.dart';
import '../../../services/order_service.dart';
import '../widgets/kitchen_order_card.dart';

/// Plays `assets/sounds/alert.wav` (AssetSource `sounds/alert.wav`).
/// Drop a replacement mp3 at `assets/sounds/alert.mp3` and change the source
/// below if you want a different tone.
class KitchenHomeScreen extends ConsumerStatefulWidget {
  const KitchenHomeScreen({super.key});

  @override
  ConsumerState<KitchenHomeScreen> createState() => _KitchenHomeScreenState();
}

class _KitchenHomeScreenState extends ConsumerState<KitchenHomeScreen> {
  final AudioPlayer _player = AudioPlayer();
  final Set<String> _busy = {};
  bool _soundReady = !kIsWeb;
  String? _banner;
  Timer? _bannerTimer;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _clock?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _enableSound() async {
    try {
      await _player.stop();
      await _player.play(AssetSource('sounds/alert.wav'));
    } catch (_) {
      // Unlock still succeeds so later arrivals can try again.
    }
    if (mounted) setState(() => _soundReady = true);
  }

  Future<void> _onArrival(CafeOrder order) async {
    setState(() => _banner = 'New order · token ${formatToken(order.tokenNo)}');
    _bannerTimer?.cancel();
    _bannerTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _banner = null);
    });
    if (!_soundReady) return;
    try {
      await _player.stop();
      await _player.play(AssetSource('sounds/alert.wav'));
    } catch (_) {
      // A missing sound file should not block the board.
    }
  }

  Future<void> _advance(CafeOrder order) async {
    final next = nextKitchenStatus(order.status);
    if (next == null || _busy.contains(order.id)) return;
    setState(() => _busy.add(order.id));
    try {
      await ref.read(orderServiceProvider).updateStatus(order.id, next);
    } catch (error) {
      if (mounted) {
        final message = error is OrderException ? error.message : friendlyDataError(error);
        AppSnack.show(context, message);
      }
    } finally {
      if (mounted) setState(() => _busy.remove(order.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    if (!kIsWeb) {
      final canScan = user?.role == UserRole.kitchen && user?.restaurantId != null;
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
        body: PortalPhoneNotice(
          onScan: canScan ? () => context.push(AppRoutes.kitchenScan) : null,
        ),
      );
    }
    final restaurantId = user?.restaurantId;
    if (restaurantId == null) {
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
        body: const EmptyView(
          icon: Icons.store_mall_directory_outlined,
          title: 'No restaurant assigned',
          message: 'Set restaurantId on this kitchen user in the Firebase console.',
        ),
      );
    }

    return _KitchenSession(
      restaurantId: restaurantId,
      banner: _banner,
      soundReady: _soundReady,
      onEnableSound: _enableSound,
      busy: _busy,
      now: DateTime.now(),
      onArrival: _onArrival,
      onAdvance: _advance,
      onSignOut: () => ref.read(authServiceProvider).signOut(),
    );
  }
}

class _KitchenSession extends ConsumerWidget {
  const _KitchenSession({
    required this.restaurantId,
    required this.banner,
    required this.soundReady,
    required this.onEnableSound,
    required this.busy,
    required this.now,
    required this.onArrival,
    required this.onAdvance,
    required this.onSignOut,
  });

  final String restaurantId;
  final String? banner;
  final bool soundReady;
  final VoidCallback onEnableSound;
  final Set<String> busy;
  final DateTime now;
  final Future<void> Function(CafeOrder order) onArrival;
  final Future<void> Function(CafeOrder order) onAdvance;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(kitchenArrivalsProvider(restaurantId), (previous, next) {
      final arrivals = next.value;
      if (arrivals == null || arrivals.isEmpty) return;
      onArrival(arrivals.last);
    });

    final orders = ref.watch(kitchenOrdersProvider(restaurantId));
    final place = ref.watch(restaurantProvider(restaurantId)).value;
    final title = place?.name ?? 'Kitchen';
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Scan ticket',
            onPressed: () => context.push(AppRoutes.kitchenScan),
            icon: const Icon(Icons.qr_code_scanner_rounded),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: onSignOut,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          if (!soundReady)
            Material(
              color: scheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Browsers block sound until you enable it.',
                        style: text.bodyMedium?.copyWith(color: scheme.onSecondaryContainer),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilledButton(
                      onPressed: onEnableSound,
                      child: const Text('Enable sound'),
                    ),
                  ],
                ),
              ),
            ),
          if (banner != null)
            Material(
              color: scheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Icon(Icons.notifications_active_rounded, color: scheme.onPrimaryContainer),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        banner!,
                        style: text.titleMedium?.copyWith(color: scheme.onPrimaryContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ).animate().fadeIn(duration: 180.ms).shimmer(duration: 700.ms),
          Expanded(
            child: AsyncView(
              value: orders,
              onRetry: () => ref.invalidate(kitchenOrdersProvider(restaurantId)),
              data: (list) => _Board(
                orders: list,
                busy: busy,
                now: now,
                onAdvance: onAdvance,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({
    required this.orders,
    required this.busy,
    required this.now,
    required this.onAdvance,
  });

  final List<CafeOrder> orders;
  final Set<String> busy;
  final DateTime now;
  final Future<void> Function(CafeOrder order) onAdvance;

  @override
  Widget build(BuildContext context) {
    final lanes = {
      for (final column in kitchenColumns)
        column: ordersInColumn(orders, column, now),
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 900) {
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final column in kitchenColumns) ...[
                  Expanded(
                    child: _Lane(
                      column: column,
                      orders: lanes[column]!,
                      busy: busy,
                      onAdvance: onAdvance,
                    ),
                  ),
                  if (column != KitchenColumn.ready) const SizedBox(width: AppSpacing.md),
                ],
              ],
            ),
          );
        }
        return DefaultTabController(
          length: kitchenColumns.length,
          child: Column(
            children: [
              TabBar(
                isScrollable: true,
                tabs: [
                  for (final column in kitchenColumns)
                    Tab(text: '${kitchenColumnLabel(column)} (${lanes[column]!.length})'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    for (final column in kitchenColumns)
                      _Lane(
                        column: column,
                        orders: lanes[column]!,
                        busy: busy,
                        onAdvance: onAdvance,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Lane extends StatelessWidget {
  const _Lane({
    required this.column,
    required this.orders,
    required this.busy,
    required this.onAdvance,
    this.showTitle = true,
  });

  final KitchenColumn column;
  final List<CafeOrder> orders;
  final Set<String> busy;
  final Future<void> Function(CafeOrder order) onAdvance;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final title = kitchenColumnLabel(column);
    final message = column == KitchenColumn.upcoming
        ? 'Scheduled tickets move here until 10 minutes before pickup.'
        : 'New tickets will land in this lane.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showTitle)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              '$title (${orders.length})',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        Expanded(
          child: orders.isEmpty
              ? EmptyView(
                  icon: Icons.check_circle_outline,
                  title: 'All clear',
                  message: message,
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: orders.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return KitchenOrderCard(
                      order: order,
                      busy: busy.contains(order.id),
                      onAdvance: () => onAdvance(order),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

