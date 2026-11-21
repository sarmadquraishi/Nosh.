import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/pickup_time.dart';
import '../../../core/utils/wait_time.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/catalog_provider.dart';
import '../../../providers/order_provider.dart';
import '../../../services/order_service.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  bool _placing = false;
  bool _schedule = false;
  TimeOfDay? _pickup;

  Future<void> _pickTime(String restaurantId) async {
    final place = ref.read(restaurantProvider(restaurantId)).value;
    final picked = await showTimePicker(
      context: context,
      initialTime: _pickup ?? TimeOfDay.now(),
    );
    if (picked == null || !mounted) return;
    setState(() => _pickup = picked);
    if (place == null) return;
    final now = DateTime.now();
    final candidate = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
    final problem = pickupProblem(
      pickup: candidate,
      now: now,
      isOpen: place.isOpen,
      openMinutes: place.openMinutes,
      closeMinutes: place.closeMinutes,
    );
    if (problem != null) AppSnack.show(context, problem);
  }

  Future<void> _place() async {
    if (_placing) return;
    final user = ref.read(currentUserProvider);
    final cart = ref.read(cartProvider);
    if (user == null || cart.isEmpty || cart.restaurantId == null) return;
    final place = ref.read(restaurantProvider(cart.restaurantId!)).value;
    DateTime? pickupTime;
    if (_schedule) {
      if (place == null || _pickup == null) {
        AppSnack.show(context, 'Choose a pickup time first.');
        return;
      }
      final now = DateTime.now();
      pickupTime = DateTime(now.year, now.month, now.day, _pickup!.hour, _pickup!.minute);
      final problem = pickupProblem(
        pickup: pickupTime,
        now: now,
        isOpen: place.isOpen,
        openMinutes: place.openMinutes,
        closeMinutes: place.closeMinutes,
      );
      if (problem != null) {
        AppSnack.show(context, problem);
        return;
      }
    }
    setState(() => _placing = true);
    try {
      final placed = await ref.read(orderServiceProvider).placeOrder(
            user: user,
            cart: cart,
            pickupTime: pickupTime,
          );
      ref.read(cartProvider.notifier).clear();
      if (mounted) context.pushReplacement(AppRoutes.ticket(placed.id));
    } catch (error) {
      if (mounted) {
        final message = error is OrderException
            ? error.message
            : friendlyDataError(error);
        AppSnack.show(context, message);
      }
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final place = cart.restaurantId == null
        ? null
        : ref.watch(restaurantProvider(cart.restaurantId!)).value;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final wait = estimateWaitMinutes(
      activeOrders: ref.watch(restaurantLoadProvider(cart.restaurantId ?? '')),
      avgPrepMinutes: place?.avgPrepMinutes ?? 3,
    );
    final hours = place == null
        ? null
        : '${formatClockMinutes(place.openMinutes)} – ${formatClockMinutes(place.closeMinutes)}';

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
                Text(cart.restaurantName ?? 'Order', style: text.headlineSmall),
                if (cart.cafeteriaName != null)
                  Text(
                    cart.cafeteriaName!,
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: Column(
                    children: [
                      for (final line in cart.lines)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${line.quantity} × ${line.item.name}',
                                  style: text.bodyLarge,
                                ),
                              ),
                              Text(formatRupees(line.lineTotalAmount), style: text.bodyLarge),
                            ],
                          ),
                        ),
                      const Divider(),
                      Row(
                        children: [
                          Text('Total', style: text.titleMedium),
                          const Spacer(),
                          Text(
                            formatRupees(cart.total),
                            style: text.titleLarge?.copyWith(color: scheme.primary),
                          ),
                        ],
                      ),
                    ],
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
                Text(
                  'About $wait min wait if you order now.',
                  style: text.bodyLarge,
                ),
                if (hours != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Open $hours',
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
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
                  onChanged: place == null
                      ? null
                      : (value) => setState(() {
                            _schedule = value;
                            if (!value) _pickup = null;
                          }),
                ),
                if (_schedule && cart.restaurantId != null)
                  AppButton(
                    label: _pickup == null ? 'Choose pickup time' : 'Change pickup time',
                    variant: AppButtonVariant.outlined,
                    onPressed: () => _pickTime(cart.restaurantId!),
                  ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Place order',
                  loading: _placing,
                  onPressed: _place,
                ),
              ],
            ),
    );
  }
}
