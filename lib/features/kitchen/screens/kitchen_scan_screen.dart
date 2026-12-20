import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/order_codes.dart';
import '../../../core/utils/scan_outcome.dart';
import '../../../core/utils/ticket_heading.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../models/cafe_order.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/order_provider.dart';
import '../../../services/order_service.dart';
import '../widgets/collect_dialog.dart';

class KitchenScanScreen extends ConsumerStatefulWidget {
  const KitchenScanScreen({super.key});

  @override
  ConsumerState<KitchenScanScreen> createState() => _KitchenScanScreenState();
}

class _KitchenScanScreenState extends ConsumerState<KitchenScanScreen> {
  bool _busy = false;
  String? _message;
  CafeOrder? _confirmed;
  String? _lastCode;
  final _manual = TextEditingController();

  @override
  void dispose() {
    _manual.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_busy || _confirmed != null) return;
    final code = capture.barcodes
        .map((barcode) => barcode.rawValue)
        .whereType<String>()
        .firstOrNull;
    if (code == null || code == _lastCode) return;
    await _submit(code);
  }

  Future<void> _submit(String code) async {
    if (_busy || _confirmed != null) return;
    final trimmed = code.trim();
    if (trimmed.isEmpty || trimmed == _lastCode) return;
    final restaurantId = ref.read(currentUserProvider)?.restaurantId;
    if (restaurantId == null) return;
    setState(() {
      _busy = true;
      _lastCode = trimmed;
      _message = null;
    });
    try {
      final order = await ref.read(orderServiceProvider).fetchByScanCode(
            restaurantId: restaurantId,
            code: trimmed,
          );
      final outcome = classifyScan(order: order, restaurantId: restaurantId);
      if (outcome != ScanOutcome.ready || order == null) {
        if (mounted) {
          setState(() => _message = scanOutcomeMessage(outcome));
        }
        return;
      }
      if (!mounted) return;
      final collected = await showCollectDialog(
        context: context,
        order: order,
        staffRestaurantId: restaurantId,
        orders: ref.read(orderServiceProvider),
        lockout: ref.read(pickupLockoutProvider),
      );
      if (!mounted) return;
      if (collected) {
        setState(() => _confirmed = order);
      } else {
        setState(() => _lastCode = null);
      }
    } catch (error) {
      if (mounted) {
        final message = error is OrderException ? error.message : friendlyDataError(error);
        setState(() => _message = message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    if (user?.restaurantId == null) {
      return const Scaffold(
        body: EmptyView(
          icon: Icons.store_mall_directory_outlined,
          title: 'No restaurant assigned',
          message: 'Set restaurantId on this kitchen user in the Firebase console.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Scan ticket')),
      body: _confirmed == null
          ? Column(
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MobileScanner(onDetect: _onDetect),
                      if (_busy) const Center(child: CircularProgressIndicator()),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    children: [
                      Text(
                        _message ?? 'Point the camera at the student’s ticket QR, or type it below.',
                        style: text.bodyLarge?.copyWith(
                          color: _message == null ? scheme.onSurfaceVariant : scheme.error,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _manual,
                        label: 'Order ID or token',
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: _submit,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        label: 'Verify',
                        loading: _busy,
                        onPressed: () => _submit(_manual.text),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_rounded, size: 96, color: scheme.primary)
                        .animate()
                        .scale(begin: const Offset(0.6, 0.6), duration: 350.ms)
                        .fadeIn(),
                    const SizedBox(height: AppSpacing.md),
                    Text('Collected', style: text.headlineMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Token ${formatToken(_confirmed!.tokenNo)} at ${ticketHeading(restaurantName: _confirmed!.restaurantName, cafeteriaName: _confirmed!.cafeteriaName).title} is marked collected.',
                      style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppButton(
                      label: 'Scan another',
                      onPressed: () => setState(() {
                        _confirmed = null;
                        _lastCode = null;
                        _message = null;
                      }),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
