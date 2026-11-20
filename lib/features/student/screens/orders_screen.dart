import 'package:flutter/material.dart';

import '../../../core/widgets/empty_view.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: EmptyView(
        icon: Icons.receipt_long_outlined,
        title: 'No orders yet',
        message: 'When you place an order, the ticket will live here.',
      ),
    );
  }
}
