import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/kitchen_lanes.dart';
import '../../../core/utils/order_codes.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../models/cafe_order.dart';
import '../../../models/order_status.dart';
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
  String? _banner;
  Timer? _bannerTimer;

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _onArrival(CafeOrder order) async {
    setState(() => _banner = 'New order · token ${formatToken(order.tokenNo)}');
    _bannerTimer?.cancel();
    _bannerTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _banner = null);
    });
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
    final cafeteriaId = user?.cafeteriaId;
    if (cafeteriaId == null) {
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
          title: 'No cafeteria assigned',
          message: 'Set cafeteriaId on this kitchen user in the Firebase console.',
        ),
      );
    }

    return _KitchenSession(
      cafeteriaId: cafeteriaId,
      banner: _banner,
      busy: _busy,
      onArrival: _onArrival,
      onAdvance: _advance,
      onSignOut: () => ref.read(authServiceProvider).signOut(),
    );
  }
}

class _KitchenSession extends ConsumerWidget {
  const _KitchenSession({
    required this.cafeteriaId,
    required this.banner,
    required this.busy,
    required this.onArrival,
    required this.onAdvance,
    required this.onSignOut,
  });

  final String cafeteriaId;
  final String? banner;
  final Set<String> busy;
  final Future<void> Function(CafeOrder order) onArrival;
  final Future<void> Function(CafeOrder order) onAdvance;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(kitchenArrivalsProvider(cafeteriaId), (previous, next) {
      final arrivals = next.value;
      if (arrivals == null || arrivals.isEmpty) return;
      onArrival(arrivals.last);
    });

    final orders = ref.watch(kitchenOrdersProvider(cafeteriaId));
    final place = ref.watch(cafeteriaProvider(cafeteriaId)).value;
    final title = place?.name ?? 'Kitchen';
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: onSignOut,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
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
              onRetry: () => ref.invalidate(kitchenOrdersProvider(cafeteriaId)),
              data: (list) => _Board(
                orders: list,
                busy: busy,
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
    required this.onAdvance,
  });

  final List<CafeOrder> orders;
  final Set<String> busy;
  final Future<void> Function(CafeOrder order) onAdvance;

  @override
  Widget build(BuildContext context) {
    final lanes = <OrderStatus, List<CafeOrder>>{
      OrderStatus.pending: ordersInLane(orders, OrderStatus.pending),
      OrderStatus.preparing: ordersInLane(orders, OrderStatus.preparing),
      OrderStatus.ready: ordersInLane(orders, OrderStatus.ready),
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 960) {
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final status in lanes.keys) ...[
                  Expanded(child: _Lane(status: status, orders: lanes[status]!, busy: busy, onAdvance: onAdvance)),
                  if (status != OrderStatus.ready) const SizedBox(width: AppSpacing.md),
                ],
              ],
            ),
          );
        }
        return DefaultTabController(
          length: 3,
          child: Column(
            children: [
              TabBar(
                tabs: [
                  Tab(text: 'New (${lanes[OrderStatus.pending]!.length})'),
                  Tab(text: 'Preparing (${lanes[OrderStatus.preparing]!.length})'),
                  Tab(text: 'Ready (${lanes[OrderStatus.ready]!.length})'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    for (final status in lanes.keys)
                      _Lane(
                        status: status,
                        orders: lanes[status]!,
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
    required this.status,
    required this.orders,
    required this.busy,
    required this.onAdvance,
    this.showTitle = true,
  });

  final OrderStatus status;
  final List<CafeOrder> orders;
  final Set<String> busy;
  final Future<void> Function(CafeOrder order) onAdvance;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final title = switch (status) {
      OrderStatus.pending => 'New',
      OrderStatus.preparing => 'Preparing',
      OrderStatus.ready => 'Ready',
      _ => status.label,
    };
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
              ? const EmptyView(
                  icon: Icons.check_circle_outline,
                  title: 'All clear',
                  message: 'New tickets will land in this lane.',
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
