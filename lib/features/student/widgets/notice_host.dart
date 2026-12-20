import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/router/app_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/order_codes.dart';
import '../../../core/utils/payment_flow.dart';
import '../../../core/utils/ticket_heading.dart';
import '../../../models/order_status.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/notice_provider.dart';
import '../../../providers/order_provider.dart';

/// Foreground FCM banner plus the in-app "order ready" fallback.
class NoticeHost extends ConsumerStatefulWidget {
  const NoticeHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<NoticeHost> createState() => _NoticeHostState();
}

class _NoticeHostState extends ConsumerState<NoticeHost> {
  final Map<String, OrderStatus> _seen = {};
  var _primed = false;

  @override
  Widget build(BuildContext context) {
    ref.watch(notificationBindProvider);
    final user = ref.watch(currentUserProvider);
    final pendingTicket = ref.watch(pendingTicketProvider);
    if (pendingTicket != null && user != null) {
      final orderId = pendingTicket;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(pendingTicketProvider.notifier).clear();
        if (user.role.isCampus) {
          ref.read(routerProvider).go(AppRoutes.ticket(orderId));
        }
      });
    }
    ref.listen(nowProvider, (_, next) {
      if (user?.role.isCampus != true) return;
      final orders = ref.read(myOrdersProvider).value;
      final clock = next.value;
      if (orders == null || clock == null) return;
      for (final order in orders) {
        if (shouldExpireUnpaidOnline(order, clock)) {
          ref.read(orderServiceProvider).cancel(order.id);
        }
      }
    });
    ref.listen(myOrdersProvider, (previous, next) {
      if (user?.role.isCampus != true) return;
      final orders = next.value;
      if (orders == null) return;
      if (!_primed) {
        for (final order in orders) {
          _seen[order.id] = order.status;
        }
        _primed = true;
        return;
      }
      for (final order in orders) {
        if (shouldExpireUnpaidOnline(order, DateTime.now())) {
          ref.read(orderServiceProvider).cancel(order.id);
        }
        final before = _seen[order.id];
        _seen[order.id] = order.status;
        final becameReady = order.status == OrderStatus.ready &&
            before != null &&
            before != OrderStatus.ready;
        if (!becameReady) continue;
        HapticFeedback.vibrate();
        HapticFeedback.heavyImpact();
        final place = ticketHeading(
          restaurantName: order.restaurantName,
          cafeteriaName: order.cafeteriaName,
        );
        ref.read(noticeProvider.notifier).show(
              'Your order is ready',
              'Token ${formatToken(order.tokenNo)} at ${place.title} is ready for pickup.',
            );
      }
    });

    final notice = ref.watch(noticeProvider);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Stack(
      children: [
        widget.child,
        if (notice != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Material(
                  color: scheme.primaryContainer,
                  elevation: 6,
                  borderRadius: BorderRadius.circular(AppSpacing.radius),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        Icon(Icons.notifications_active_rounded, color: scheme.onPrimaryContainer),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                notice.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleSmall?.copyWith(color: scheme.onPrimaryContainer),
                              ),
                              Text(
                                notice.body,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodyMedium?.copyWith(color: scheme.onPrimaryContainer),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Dismiss',
                          onPressed: () => ref.read(noticeProvider.notifier).dismiss(),
                          icon: Icon(Icons.close_rounded, color: scheme.onPrimaryContainer),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
