import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../providers/cart_provider.dart';

Future<void> showCartSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => const CartSheet(),
  );
}

class CartBar extends StatelessWidget {
  const CartBar({required this.onOpen, required this.count, required this.total, super.key});

  final VoidCallback onOpen;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Material(
      color: scheme.primary,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Text(
                '$count ${count == 1 ? 'item' : 'items'}',
                style: text.titleSmall?.copyWith(color: scheme.onPrimary),
              ),
              const Spacer(),
              Text(
                formatRupees(total),
                style: text.titleSmall?.copyWith(color: scheme.onPrimary),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(Icons.expand_less_rounded, color: scheme.onPrimary),
            ],
          ),
        ),
      ),
    );
  }
}

class CartSheet extends ConsumerStatefulWidget {
  const CartSheet({super.key});

  @override
  ConsumerState<CartSheet> createState() => _CartSheetState();
}

class _CartSheetState extends ConsumerState<CartSheet> {
  late final TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    _notes = TextEditingController(text: ref.read(cartProvider).notes);
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.lg + bottom),
      child: cart.isEmpty
          ? const SizedBox(
              height: 160,
              child: Center(child: Text('Your cart is empty.')),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cart.restaurantName ?? cart.cafeteriaName ?? 'Cart', style: text.headlineSmall),
                const SizedBox(height: AppSpacing.md),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.36,
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: cart.lines.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, index) {
                      final line = cart.lines[index];
                      return Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(line.item.name, style: text.titleSmall),
                                Text(
                                  formatRupees(line.lineTotalAmount),
                                  style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Decrease',
                            onPressed: () => ref
                                .read(cartProvider.notifier)
                                .setQuantity(line.item.id, line.quantity - 1),
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text('${line.quantity}', style: text.titleMedium),
                          IconButton(
                            tooltip: 'Increase',
                            onPressed: () => ref
                                .read(cartProvider.notifier)
                                .setQuantity(line.item.id, line.quantity + 1),
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  controller: _notes,
                  label: 'Notes for the kitchen',
                  maxLines: 2,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (value) => ref.read(cartProvider.notifier).setNotes(value),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Text('Total', style: text.titleMedium),
                    const Spacer(),
                    Text(formatRupees(cart.total), style: text.titleLarge),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: 'Checkout',
                  onPressed: () {
                    ref.read(cartProvider.notifier).setNotes(_notes.text);
                    final router = GoRouter.of(context);
                    Navigator.of(context).pop();
                    router.push(AppRoutes.checkout);
                  },
                ),
              ],
            ),
    );
  }
}
