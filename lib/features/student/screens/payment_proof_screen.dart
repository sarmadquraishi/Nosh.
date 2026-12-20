import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/proof_image.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/async_view.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/order_provider.dart';

class PaymentProofScreen extends ConsumerStatefulWidget {
  const PaymentProofScreen({
    required this.orderGroupId,
    required this.orderIds,
    required this.restaurantIds,
    required this.amount,
    required this.method,
    this.imageSource,
    super.key,
  });

  final String orderGroupId;
  final List<String> orderIds;
  final List<String> restaurantIds;
  final int amount;
  final String method;
  final ProofImageSource? imageSource;

  @override
  ConsumerState<PaymentProofScreen> createState() => _PaymentProofScreenState();
}

class _PaymentProofScreenState extends ConsumerState<PaymentProofScreen> {
  late final ProofImageSource _source = widget.imageSource ?? GalleryProofImageSource();
  String? _base64;
  bool _busy = false;
  String? _error;

  Future<void> _pick() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final jpeg = await _source.pickCompressed();
      if (jpeg == null) {
        if (mounted) setState(() => _error = 'Choose a screenshot under 300 KB.');
        return;
      }
      if (mounted) setState(() => _base64 = encodeProofBase64(jpeg));
    } catch (error) {
      if (mounted) setState(() => _error = 'That image could not be prepared.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    final image = _base64;
    final user = ref.read(currentUserProvider);
    if (image == null || user == null || _busy) return;
    setState(() => _busy = true);
    try {
      final service = ref.read(orderServiceProvider);
      await service.savePaymentProof(
        orderGroupId: widget.orderGroupId,
        userId: user.id,
        orderIds: widget.orderIds,
        restaurantIds: widget.restaurantIds,
        imageBase64: image,
        amount: widget.amount,
        method: widget.method,
      );
      await service.markAwaitingVerification(widget.orderIds);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() => _error = friendlyDataError(error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final bytes = _base64 == null ? null : base64Decode(_base64!);
    return Scaffold(
      appBar: AppBar(title: const Text('Payment screenshot')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text('Attach the payment receipt', style: text.headlineSmall),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${formatRupees(widget.amount)} · ${widget.method}',
            style: text.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'The kitchen sees this order only after you upload a screenshot.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (bytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radius),
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(_error!, style: text.bodyLarge?.copyWith(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: bytes == null ? 'Choose screenshot' : 'Choose a different screenshot',
            variant: AppButtonVariant.outlined,
            loading: _busy && bytes == null,
            onPressed: _busy ? null : _pick,
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'Submit for verification',
            loading: _busy && bytes != null,
            onPressed: bytes == null || _busy ? null : _submit,
          ),
        ],
      ),
    );
  }
}
