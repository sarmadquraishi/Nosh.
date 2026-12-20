import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/payment_flow.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../models/payment.dart';
import '../../../services/payment_service.dart';

final paymentServiceProvider = Provider<PaymentService>(
  (ref) => const SimulatedPaymentService(),
);

/// Result of a successful simulated charge. The checkout still has to upload a proof.
class PaidOnline {
  const PaidOnline({required this.paymentRef, required this.channel});

  final String paymentRef;
  final OnlineChannel channel;
}

class PaymentGatewayScreen extends ConsumerStatefulWidget {
  const PaymentGatewayScreen({required this.amountLabel, super.key});

  final String amountLabel;

  @override
  ConsumerState<PaymentGatewayScreen> createState() => _PaymentGatewayScreenState();
}

class _PaymentGatewayScreenState extends ConsumerState<PaymentGatewayScreen> {
  final _cardNumber = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();
  final _holder = TextEditingController();
  final _phone = TextEditingController();
  OnlineChannel _channel = OnlineChannel.card;
  bool _processing = false;
  String? _error;

  @override
  void dispose() {
    _cardNumber.dispose();
    _expiry.dispose();
    _cvv.dispose();
    _holder.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    if (_processing) return;
    setState(() {
      _processing = true;
      _error = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    final decision = ref.read(paymentServiceProvider).charge(
          GatewayInput(
            channel: _channel,
            now: DateTime.now(),
            cardNumber: _cardNumber.text,
            expiry: _expiry.text,
            cvv: _cvv.text,
            holder: _holder.text,
            phone: _phone.text,
          ),
        );
    if (!decision.accepted || decision.paymentRef == null) {
      setState(() {
        _processing = false;
        _error = decision.message ?? 'The payment did not go through.';
      });
      return;
    }
    Navigator.pop(
      context,
      PaidOnline(paymentRef: decision.paymentRef!, channel: _channel),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Pay now')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          Text('Pay ${widget.amountLabel}', style: text.headlineSmall),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'This is a simulated gateway. No bank is contacted.',
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final channel in OnlineChannel.values)
                FilterChip(
                  label: Text(_channelLabel(channel)),
                  selected: _channel == channel,
                  onSelected: _processing
                      ? null
                      : (_) => setState(() {
                            _channel = channel;
                            _error = null;
                          }),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_channel == OnlineChannel.card) ...[
            AppTextField(controller: _cardNumber, label: 'Card number', keyboardType: TextInputType.number),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _expiry, label: 'Expiry MM/YY'),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _cvv, label: 'CVV', keyboardType: TextInputType.number),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _holder, label: 'Name on card'),
          ] else ...[
            AppTextField(
              controller: _phone,
              label: _channel == OnlineChannel.jazzCash ? 'JazzCash number' : 'Easypaisa number',
              keyboardType: TextInputType.phone,
            ),
          ],
          if (_processing) ...[
            const SizedBox(height: AppSpacing.lg),
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: AppSpacing.sm),
            Text('Contacting the gateway…', style: text.bodyMedium, textAlign: TextAlign.center),
          ],
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(_error!, style: text.bodyLarge?.copyWith(color: scheme.error)),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Pay ${widget.amountLabel}',
            loading: _processing,
            onPressed: _processing ? null : _pay,
          ),
        ],
      ),
    );
  }

  String _channelLabel(OnlineChannel channel) {
    return switch (channel) {
      OnlineChannel.card => 'Card',
      OnlineChannel.jazzCash => 'JazzCash',
      OnlineChannel.easyPaisa => 'Easypaisa',
    };
  }
}
