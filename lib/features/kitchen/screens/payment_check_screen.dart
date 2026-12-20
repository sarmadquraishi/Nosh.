import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/async_view.dart';
import '../../../services/order_service.dart';
import '../../../models/cafe_order.dart';
import '../../../models/payment.dart';
import '../../../providers/order_provider.dart';

class PaymentCheckScreen extends ConsumerStatefulWidget {
  const PaymentCheckScreen({required this.order, super.key});

  final CafeOrder order;

  @override
  ConsumerState<PaymentCheckScreen> createState() => _PaymentCheckScreenState();
}

class _PaymentCheckScreenState extends ConsumerState<PaymentCheckScreen> {
  final _reason = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _decide(PaymentStatus next) async {
    if (_busy) return;
    if (next == PaymentStatus.rejected && _reason.text.trim().isEmpty) {
      AppSnack.show(context, 'Add a reason for the rejection.');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(orderServiceProvider).decidePayment(
            orderId: widget.order.id,
            next: next,
            rejectReason: _reason.text,
          );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        final message = error is OrderException ? error.message : friendlyDataError(error);
        AppSnack.show(context, message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final proof = ref.watch(paymentProofProvider(widget.order.orderGroupId));
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Payment check')),
      body: AsyncView(
        value: proof,
        onRetry: () => ref.invalidate(paymentProofProvider(widget.order.orderGroupId)),
        isEmpty: (value) => value == null,
        emptyTitle: 'No screenshot yet',
        emptyMessage: 'The student has not attached a payment screenshot.',
        data: (value) {
          if (value == null) return const SizedBox.shrink();
          final image = value['imageBase64'];
          final bytes = image is String && image.isNotEmpty ? base64Decode(image) : null;
          final method = value['method']?.toString() ?? widget.order.paymentMethod.label;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Text(formatRupees(widget.order.total), style: text.headlineSmall),
              const SizedBox(height: AppSpacing.xs),
              Text(method, style: text.titleMedium),
              const SizedBox(height: AppSpacing.md),
              if (bytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radius),
                  child: Image.memory(bytes, fit: BoxFit.contain),
                ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(controller: _reason, label: 'Rejection reason'),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'Verify payment',
                loading: _busy,
                onPressed: _busy ? null : () => _decide(PaymentStatus.verified),
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'Reject',
                variant: AppButtonVariant.outlined,
                onPressed: _busy ? null : () => _decide(PaymentStatus.rejected),
              ),
            ],
          );
        },
      ),
    );
  }
}
