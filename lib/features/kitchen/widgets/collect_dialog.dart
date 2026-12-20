import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/pickup_code.dart';
import '../../../core/widgets/app_button.dart';
import '../../../models/cafe_order.dart';
import '../../../models/payment.dart';
import '../../../services/order_service.dart';

Future<bool> showCollectDialog({
  required BuildContext context,
  required CafeOrder order,
  required String staffRestaurantId,
  required OrderService orders,
  required PickupLockout lockout,
}) async {
  final collected = await showDialog<bool>(
    context: context,
    builder: (context) => _CollectCodeDialog(
      order: order,
      staffRestaurantId: staffRestaurantId,
      orders: orders,
      lockout: lockout,
    ),
  );
  return collected ?? false;
}

class _CollectCodeDialog extends StatefulWidget {
  const _CollectCodeDialog({
    required this.order,
    required this.staffRestaurantId,
    required this.orders,
    required this.lockout,
  });

  final CafeOrder order;
  final String staffRestaurantId;
  final OrderService orders;
  final PickupLockout lockout;

  @override
  State<_CollectCodeDialog> createState() => _CollectCodeDialogState();
}

class _CollectCodeDialogState extends State<_CollectCodeDialog> {
  final _code = TextEditingController();
  bool _cashReceived = false;
  bool _busy = false;
  String? _error;

  bool get _needsCash =>
      widget.order.paymentMethod == PaymentMethod.counter &&
      widget.order.paymentStatus == PaymentStatus.cashDue;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final now = DateTime.now();
    if (widget.lockout.isLocked(widget.order.id, now)) {
      setState(() => _error = collectBlockMessage(CollectBlock.locked));
      return;
    }
    final block = collectBlock(
      staffRestaurantId: widget.staffRestaurantId,
      order: widget.order,
      cashReceivedChecked: _cashReceived,
      locked: false,
    );
    if (block != null) {
      setState(() => _error = collectBlockMessage(block));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.orders.markCollected(
        order: widget.order,
        staffRestaurantId: widget.staffRestaurantId,
        code: _code.text.trim(),
        cashReceivedChecked: _cashReceived,
      );
      widget.lockout.reset(widget.order.id);
      if (mounted) Navigator.of(context).pop(true);
    } on OrderException catch (error) {
      if (error.message == wrongPickupCodeMessage) {
        widget.lockout.recordWrong(widget.order.id, DateTime.now());
      }
      if (!mounted) return;
      final locked = widget.lockout.isLocked(widget.order.id, DateTime.now());
      setState(() {
        _error = locked ? collectBlockMessage(CollectBlock.locked) : error.message;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final locked = widget.lockout.isLocked(widget.order.id, DateTime.now());
    return AlertDialog(
      title: const Text('Mark collected'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ask the student for the 4-digit code on their ticket.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _code,
            enabled: !_busy && !locked,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            maxLength: 4,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Pickup code',
              counterText: '',
            ),
            onSubmitted: (_) => _confirm(),
          ),
          if (_needsCash) ...[
            const SizedBox(height: AppSpacing.sm),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _cashReceived,
              onChanged: _busy || locked
                  ? null
                  : (value) => setState(() => _cashReceived = value ?? false),
              title: const Text('Cash received'),
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _error!,
              style: text.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        AppButton(
          label: 'Confirm',
          expand: false,
          loading: _busy,
          onPressed: locked ? null : _confirm,
        ),
      ],
    );
  }
}
