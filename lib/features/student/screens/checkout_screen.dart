import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utils/checkout_guard.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/wait_time.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../models/cart.dart';
import '../../../models/payment.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/catalog_provider.dart';
import '../../../providers/order_provider.dart';
import '../../../services/order_service.dart';
import '../widgets/cart_grouped_summary.dart';
import 'payment_gateway_screen.dart';
import 'payment_proof_screen.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  bool _placing = false;
  bool _schedule = false;
  TimeOfDay? _pickup;

  CartReview _review(bool checkHours) {
    final cart = ref.read(cartProvider);
    final now = ref.read(nowProvider).value ?? DateTime.now();
    return reviewCart(
      lines: cart.lines,
      restaurants: ref.read(restaurantsProvider).value,
      menu: ref.read(allMenuProvider).value,
      now: now,
      checkHours: checkHours,
    );
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _pickup ?? TimeOfDay.now(),
    );
    if (picked == null || !mounted) return;
    setState(() => _pickup = picked);
    final review = _review(false);
    final now = DateTime.now();
    final candidate = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
    final problems = scheduleProblems(
      groups: ref.read(cartProvider).groups,
      restaurants: review.places,
      pickup: candidate,
      now: now,
    );
    if (problems.isNotEmpty && mounted) AppSnack.show(context, problems.first);
  }

  Future<void> _place(PaymentMethod method) async {
    if (_placing) return;
    final user = ref.read(currentUserProvider);
    final cart = ref.read(cartProvider);
    if (user == null || cart.isEmpty) return;
    final review = _review(!_schedule);
    if (!review.ready) {
      AppSnack.show(context, 'Still checking whether these dishes are available.');
      return;
    }
    if (review.blocks.isNotEmpty) {
      AppSnack.show(context, review.blocks.first.message);
      return;
    }
    DateTime? pickupTime;
    if (_schedule) {
      if (_pickup == null) {
        AppSnack.show(context, 'Choose a pickup time first.');
        return;
      }
      final now = DateTime.now();
      pickupTime = DateTime(now.year, now.month, now.day, _pickup!.hour, _pickup!.minute);
      final problems = scheduleProblems(
        groups: cart.groups,
        restaurants: review.places,
        pickup: pickupTime,
        now: now,
      );
      if (problems.isNotEmpty) {
        AppSnack.show(context, problems.first);
        return;
      }
    }
    String paymentRef = '';
    PaidOnline? paid;
    if (method == PaymentMethod.online) {
      paid = await Navigator.of(context).push<PaidOnline>(
        MaterialPageRoute(
          builder: (_) => PaymentGatewayScreen(amountLabel: formatRupees(cart.total)),
        ),
      );
      if (paid == null || !mounted) return;
      paymentRef = paid.paymentRef;
    }
    setState(() => _placing = true);
    try {
      final placed = await ref.read(orderServiceProvider).placeOrder(
            user: user,
            cart: cart,
            pickupTime: pickupTime,
            paymentMethod: method,
            paymentRef: paymentRef,
          );
      if (method == PaymentMethod.online && paid != null && mounted) {
        await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => PaymentProofScreen(
              orderGroupId: placed.orderGroupId,
              orderIds: [for (final order in placed.orders) order.id],
              restaurantIds: [for (final order in placed.orders) order.restaurantId],
              amount: cart.total,
              method: paid!.channel.name,
            ),
          ),
        );
      }
      ref.read(cartProvider.notifier).clear();
      if (!mounted) return;
      if (placed.orders.length == 1) {
        context.pushReplacement(AppRoutes.ticket(placed.orders.first.id));
        return;
      }
      AppSnack.show(
        context,
        'Placed ${placed.orders.length} orders. Each restaurant has its own ticket.',
      );
      context.go(AppRoutes.studentOrders);
    } catch (error) {
      if (mounted) {
        final message = error is OrderException ? error.message : friendlyDataError(error);
        AppSnack.show(context, message);
      }
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final now = ref.watch(nowProvider).value ?? DateTime.now();
    final menu = ref.watch(allMenuProvider);
    final restaurants = ref.watch(restaurantsProvider);
    final review = reviewCart(
      lines: cart.lines,
      restaurants: restaurants.value,
      menu: menu.value,
      now: now,
      checkHours: !_schedule,
    );
    final catalogError = menu.hasError
        ? friendlyDataError(menu.error ?? 'error')
        : restaurants.hasError
            ? friendlyDataError(restaurants.error ?? 'error')
            : null;
    final blocked = !review.ready || review.blocks.isNotEmpty || catalogError != null;
    final scheduleProblemsNow = _schedule && _pickup != null
        ? scheduleProblems(
            groups: cart.groups,
            restaurants: review.places,
            pickup: DateTime(now.year, now.month, now.day, _pickup!.hour, _pickup!.minute),
            now: now,
          )
        : const <String>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: cart.isEmpty
          ? const EmptyView(
              icon: Icons.shopping_bag_outlined,
              title: 'Your cart is empty',
              message: 'Add something from a restaurant menu first.',
            )
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Text('Your order', style: text.headlineSmall),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: CartGroupedSummary(
                    groups: cart.groups,
                    grandTotal: cart.total,
                    blocks: review.blocks,
                    onRemoveItem: (itemId) =>
                        ref.read(cartProvider.notifier).setQuantity(itemId, 0),
                    onRemoveRestaurant: (restaurantId) =>
                        ref.read(cartProvider.notifier).removeRestaurant(restaurantId),
                  ),
                ),
                if (cart.notes.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Notes', style: text.titleSmall),
                        const SizedBox(height: AppSpacing.xs),
                        Text(cart.notes.trim(), style: text.bodyMedium),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                if (catalogError != null)
                  Text(catalogError, style: text.bodyLarge?.copyWith(color: scheme.error))
                else if (!review.ready)
                  Text('Checking the menu…', style: text.bodyLarge)
                else
                  for (final group in cart.groups)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: _WaitLine(group: group, places: review.places),
                    ),
                for (final problem in scheduleProblemsNow)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Text(
                      problem,
                      style: text.bodyMedium?.copyWith(color: scheme.error),
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Schedule pickup'),
                  subtitle: Text(
                    _schedule
                        ? (_pickup == null ? 'Choose a time' : _pickup!.format(context))
                        : 'At least 10 minutes from now, during open hours',
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  value: _schedule,
                  onChanged: (value) => setState(() {
                    _schedule = value;
                    if (!value) _pickup = null;
                  }),
                ),
                if (_schedule)
                  AppButton(
                    label: _pickup == null ? 'Choose pickup time' : 'Change pickup time',
                    variant: AppButtonVariant.outlined,
                    onPressed: _pickTime,
                  ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Pay at counter',
                  loading: _placing,
                  onPressed: blocked || scheduleProblemsNow.isNotEmpty
                      ? null
                      : () => _place(PaymentMethod.counter),
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: 'Pay now',
                  variant: AppButtonVariant.outlined,
                  loading: _placing,
                  onPressed: blocked || scheduleProblemsNow.isNotEmpty
                      ? null
                      : () => _place(PaymentMethod.online),
                ),
              ],
            ),
    );
  }
}

class _WaitLine extends ConsumerWidget {
  const _WaitLine({required this.group, required this.places});

  final CartGroup group;
  final List<RestaurantSnapshot> places;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    RestaurantSnapshot? place;
    for (final candidate in places) {
      if (candidate.id == group.restaurantId) place = candidate;
    }
    final wait = estimateWaitMinutes(
      activeOrders: ref.watch(restaurantLoadProvider(group.restaurantId)),
      avgPrepMinutes: place?.avgPrepMinutes ?? 3,
    );
    final hours = place == null
        ? null
        : '${formatClockMinutes(place.openMinutes)} – ${formatClockMinutes(place.closeMinutes)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'About $wait min at ${group.restaurantName} if you order now.',
          style: text.bodyLarge,
        ),
        if (hours != null)
          Text(
            'Open $hours',
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
      ],
    );
  }
}
