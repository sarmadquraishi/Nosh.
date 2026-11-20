import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/order_provider.dart';
import '../../../services/order_service.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  bool _placing = false;

  Future<void> _place() async {
    if (_placing) return;
    final user = ref.read(currentUserProvider);
    final cart = ref.read(cartProvider);
    if (user == null || cart.isEmpty) return;
    setState(() => _placing = true);
    try {
      final placed = await ref.read(orderServiceProvider).placeOrder(
            user: user,
            cart: cart,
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
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: cart.isEmpty
          ? const EmptyView(
              icon: Icons.shopping_bag_outlined,
              title: 'Your cart is empty',
              message: 'Add something from a cafeteria menu first.',
            )
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Text(cart.cafeteriaName ?? 'Order', style: text.headlineSmall),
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
                  'You will get a token number as soon as this order is placed.',
                  style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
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
