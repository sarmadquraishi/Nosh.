import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/order_codes.dart';
import '../../../core/utils/payment_flow.dart';
import '../../../core/utils/ticket_heading.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/async_view.dart';
import '../../../models/order_status.dart';
import '../../../models/payment.dart';
import '../../../providers/order_provider.dart';
import '../../../services/order_service.dart';
import '../widgets/order_status_stepper.dart';
import 'payment_proof_screen.dart';

class TicketScreen extends ConsumerWidget {
  const TicketScreen({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(orderProvider(orderId));
    final qrScheme = AppTheme.light().colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ticket'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.studentOrders);
            }
          },
        ),
      ),
      body: AsyncView(
        value: order,
        onRetry: () => ref.invalidate(orderProvider(orderId)),
        isEmpty: (value) => value == null,
        emptyIcon: Icons.confirmation_number_outlined,
        emptyTitle: 'Ticket not found',
        emptyMessage: 'This order may have been removed.',
        data: (value) {
          if (value == null) return const SizedBox.shrink();
          final placed = value.createdAtIsPending
              ? 'Just now'
              : DateFormat.MMMd().add_jm().format(value.createdAt);
          final heading = ticketHeading(
            restaurantName: value.restaurantName,
            cafeteriaName: value.cafeteriaName,
          );
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              AppCard(
                child: Column(
                  children: [
                    Text(
                      heading.title,
                      style: text.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    if (heading.cafeteria != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        heading.cafeteria!,
                        style: text.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Token',
                      style: text.labelLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      formatToken(value.tokenNo),
                      style: text.displayMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ).animate().fadeIn(duration: 280.ms).scale(
                          begin: const Offset(0.94, 0.94),
                        ),
                    const SizedBox(height: AppSpacing.md),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: qrScheme.surface,
                        borderRadius: BorderRadius.circular(AppSpacing.radius),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: QrImageView(
                          data: value.id,
                          size: 180,
                          backgroundColor: qrScheme.surface,
                          eyeStyle: QrEyeStyle(
                            eyeShape: QrEyeShape.square,
                            color: qrScheme.onSurface,
                          ),
                          dataModuleStyle: QrDataModuleStyle(
                            dataModuleShape: QrDataModuleShape.square,
                            color: qrScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      ref.watch(pickupCodeProvider(orderId)).value ?? '····',
                      style: text.displaySmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Give this code to the counter when collecting',
                      style: text.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Show this at the counter', style: text.bodyMedium),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              OrderStatusStepper(status: value.status),
              const SizedBox(height: AppSpacing.lg),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Order', style: text.titleMedium),
                    const SizedBox(height: AppSpacing.sm),
                    for (final line in value.items)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text('${line.quantity} × ${line.name}', style: text.bodyLarge),
                            ),
                            Text(formatRupees(line.lineTotalAmount)),
                          ],
                        ),
                      ),
                    const Divider(),
                    Row(
                      children: [
                        Text('Total', style: text.titleSmall),
                        const Spacer(),
                        Text(formatRupees(value.total), style: text.titleMedium),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(placed, style: text.bodySmall),
                    if (value.notes.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text('Notes: ${value.notes}', style: text.bodyMedium),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Text(value.paymentMethod.label, style: text.titleSmall),
                    Text(value.paymentStatus.label, style: text.bodyMedium),
                    if (value.paymentRef.isNotEmpty)
                      Text('Ref ${value.paymentRef}', style: text.bodySmall),
                    if (value.refundNote.isNotEmpty)
                      Text(value.refundNote, style: text.bodyMedium),
                    if (value.paymentRejectReason.isNotEmpty)
                      Text(value.paymentRejectReason, style: text.bodyMedium),
                  ],
                ),
              ),
              if (value.status == OrderStatus.pending &&
                  value.paymentMethod == PaymentMethod.online &&
                  canSubmitProof(value.paymentStatus)) ...[
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Upload payment screenshot',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PaymentProofScreen(
                          orderGroupId: value.orderGroupId,
                          orderIds: [value.id],
                          restaurantIds: [value.restaurantId],
                          amount: value.total,
                          method: value.paymentRef.startsWith('sim_jazz')
                              ? 'jazzCash'
                              : value.paymentRef.startsWith('sim_easy')
                                  ? 'easyPaisa'
                                  : 'card',
                        ),
                      ),
                    );
                  },
                ),
              ],
              if (value.status == OrderStatus.pending) ...[
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Cancel order',
                  variant: AppButtonVariant.outlined,
                  onPressed: () => _cancel(context, ref),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final current = ref.read(orderProvider(orderId)).value;
    final refund = current == null ? null : refundNoteForCancel(current);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this order?'),
        content: Text(
          refund == null
              ? 'You can only cancel while it is still pending.'
              : 'This paid order will be marked refund pending. You can only cancel while it is still pending.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel order'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(orderServiceProvider).cancel(orderId, refundNote: refund);
      if (context.mounted) AppSnack.show(context, 'Order cancelled.');
    } catch (error) {
      if (context.mounted) {
        final message = error is OrderException ? error.message : friendlyDataError(error);
        AppSnack.show(context, message);
      }
    }
  }
}
