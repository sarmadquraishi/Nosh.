import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/kitchen_lanes.dart';
import '../../../core/utils/order_codes.dart';
import '../../../core/utils/payment_flow.dart';
import '../../../core/utils/ticket_heading.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../features/auth/widgets/portal_phone_notice.dart';
import '../../../models/cafe_order.dart';
import '../../../models/order_status.dart';
import '../../../models/user_role.dart';
import '../../../models/payment.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/order_provider.dart';
import '../widgets/collect_dialog.dart';
import '../../../services/order_service.dart';
import '../screens/payment_check_screen.dart';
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
  final Set<String> _scheduledIds = {};
  bool _schedulePrimed = false;
  bool _soundReady = !kIsWeb;
  String? _banner;
  Timer? _bannerTimer;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;
      final restaurantId = ref.read(currentUserProvider)?.restaurantId;
      if (restaurantId != null) {
        _noticePromotions(
          ref.read(kitchenOrdersProvider(restaurantId)).value,
          alert: true,
        );
      }
      setState(() {});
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

  void _noticePromotions(List<CafeOrder>? orders, {required bool alert}) {
    if (orders == null) return;
    final now = DateTime.now();
    if (alert && _schedulePrimed) {
      final due = newlyPromotedOrders(
        previouslyScheduledIds: _scheduledIds,
        orders: orders,
        now: now,
      );
      if (due.isNotEmpty) {
        _onPromoted(due.first);
      }
    }
    _scheduledIds
      ..clear()
      ..addAll([
        for (final order in orders)
          if (isScheduledAhead(order, now)) order.id,
      ]);
    _schedulePrimed = true;
  }

  Future<void> _onPromoted(CafeOrder order) async {
    setState(() => _banner = scheduledDueBanner(order.tokenNo));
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
    if (next == OrderStatus.preparing && !kitchenMayPrepare(order)) {
      AppSnack.show(context, 'Verify the payment before starting this order.');
      return;
    }
    if (next == OrderStatus.collected) {
      final restaurantId = ref.read(currentUserProvider)?.restaurantId;
      if (restaurantId == null) return;
      await showCollectDialog(
        context: context,
        order: order,
        staffRestaurantId: restaurantId,
        orders: ref.read(orderServiceProvider),
        lockout: ref.read(pickupLockoutProvider),
      );
      return;
    }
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
    if (restaurantId != null) {
      ref.listen(kitchenOrdersProvider(restaurantId), (previous, next) {
        _noticePromotions(next.value, alert: _schedulePrimed);
      });
      final loaded = ref.watch(kitchenOrdersProvider(restaurantId));
      if (!_schedulePrimed && loaded.hasValue) {
        final snapshot = loaded.value;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _schedulePrimed) return;
          _noticePromotions(snapshot, alert: false);
        });
      }
    }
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
  });

  final String restaurantId;
  final String? banner;
  final bool soundReady;
  final VoidCallback onEnableSound;
  final Set<String> busy;
  final DateTime now;
  final Future<void> Function(CafeOrder order) onArrival;
  final Future<void> Function(CafeOrder order) onAdvance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(kitchenArrivalsProvider(restaurantId), (previous, next) {
      final arrivals = next.value;
      if (arrivals == null || arrivals.isEmpty) return;
      onArrival(arrivals.last);
    });

    final orders = ref.watch(kitchenOrdersProvider(restaurantId));
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Column(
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
                      style: const ButtonStyle(
                        minimumSize: WidgetStatePropertyAll(Size(0, 44)),
                      ),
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
            child: orders.when(
              skipLoadingOnReload: true,
              loading: () => const LoadingView(message: 'Loading the queue…'),
              error: (error, _) => ErrorView(
                message: friendlyDataError(error),
                onRetry: () => ref.invalidate(kitchenOrdersProvider(restaurantId)),
              ),
              data: (list) {
                final visible = [
                  for (final order in list)
                    if (!hiddenFromKitchen(order)) order,
                ];
                return KitchenLaneBoard(
                  orders: visible,
                  busy: busy,
                  now: now,
                  onAdvance: onAdvance,
                );
              },
            ),
          ),
        ],
      );
  }
}

/// New, Preparing, and Ready fill the height they are given and scroll on their own.
class KitchenLaneBoard extends StatelessWidget {
  const KitchenLaneBoard({
    required this.orders,
    required this.busy,
    required this.now,
    required this.onAdvance,
    super.key,
  });

  final List<CafeOrder> orders;
  final Set<String> busy;
  final DateTime now;
  final Future<void> Function(CafeOrder order) onAdvance;

  @override
  Widget build(BuildContext context) {
    final lanes = {
      for (final column in kitchenColumns) column: ordersInColumn(orders, column, now),
    };
    final done = [for (final order in orders) if (isCompletedToday(order, now)) order];
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 900;
        final showDone = constraints.maxHeight >= 280;
        final summary = kitchenSummary(orders, now);
        return Column(
          children: [
            if (showDone)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  0,
                ),
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    Chip(label: Text('In queue ${summary.inQueue}')),
                    Chip(
                      label: Text(
                        summary.averageWait == null
                            ? 'Avg wait -'
                            : 'Avg wait ${formatKitchenDuration(summary.averageWait!)}',
                      ),
                    ),
                    Chip(label: Text('Completed today ${summary.completedToday}')),
                  ],
                ),
              ),
            Expanded(child: wide ? _wideLanes(lanes) : _narrowLanes(lanes)),
            if (showDone) _DoneStrip(orders: done),
          ],
        );
      },
    );
  }

  Widget _wideLanes(Map<KitchenColumn, List<CafeOrder>> lanes) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final column in kitchenColumns) ...[
            Expanded(
              child: _Lane(
                column: column,
                orders: lanes[column]!,
                busy: busy,
                now: now,
                onAdvance: onAdvance,
              ),
            ),
            if (column != KitchenColumn.ready) const SizedBox(width: AppSpacing.md),
          ],
        ],
      ),
    );
  }

  Widget _narrowLanes(Map<KitchenColumn, List<CafeOrder>> lanes) {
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
                    now: now,
                    onAdvance: onAdvance,
                    showTitle: false,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Lane extends StatelessWidget {
  const _Lane({
    required this.column,
    required this.orders,
    required this.busy,
    required this.now,
    required this.onAdvance,
    this.showTitle = true,
  });

  final KitchenColumn column;
  final List<CafeOrder> orders;
  final Set<String> busy;
  final DateTime now;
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
              ? LayoutBuilder(
                  builder: (context, constraints) {
                    return ListView(
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(minHeight: constraints.maxHeight),
                          child: EmptyView(
                            icon: Icons.check_circle_outline,
                            title: 'All clear',
                            message: message,
                          ),
                        ),
                      ],
                    );
                  },
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: orders.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return KitchenOrderCard(
                      key: ValueKey(order.id),
                      order: order,
                      busy: busy.contains(order.id),
                      now: now,
                      onAdvance: () => onAdvance(order),
                      onPaymentCheck: order.paymentStatus == PaymentStatus.awaitingVerification
                          ? () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => PaymentCheckScreen(order: order),
                                ),
                              )
                          : null,
                    )
                        .animate(key: ValueKey('move-${order.id}'))
                        .fadeIn(duration: 220.ms)
                        .slideY(begin: 0.06, end: 0, duration: 220.ms);
                  },
                ),
        ),
      ],
    );
  }
}

class _DoneStrip extends StatelessWidget {
  const _DoneStrip({required this.orders});

  final List<CafeOrder> orders;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      child: SizedBox(
        height: 132,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Completed today (${orders.length})', style: text.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: orders.isEmpty
                    ? Text(
                        'Collected and cancelled tickets from today show up here.',
                        style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                      )
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: orders.length,
                        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final order = orders[index];
                          return Chip(
                            label: Text(
                              '${formatToken(order.tokenNo)} · ${completedPlaceLabel(restaurantName: order.restaurantName, cafeteriaName: order.cafeteriaName)} · ${order.status.label}',
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

