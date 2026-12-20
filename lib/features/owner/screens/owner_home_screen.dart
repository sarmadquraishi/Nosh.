import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../features/admin/screens/dashboard_screen.dart';
import '../../../features/auth/widgets/portal_phone_notice.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/catalog_provider.dart';

class OwnerHomeScreen extends ConsumerWidget {
  const OwnerHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!kIsWeb) {
      return Scaffold(
        appBar: AppBar(title: const Text('Owner')),
        body: const PortalPhoneNotice(),
      );
    }
    final restaurantId = ref.watch(currentUserProvider)?.restaurantId;
    if (restaurantId == null) {
      return const EmptyView(
        icon: Icons.store_mall_directory_outlined,
        title: 'No restaurant assigned',
        message: 'Ask the campus admin to set restaurantId on this owner account.',
      );
    }
    return Column(
      children: [
        _OpenSwitch(restaurantId: restaurantId),
        Expanded(child: DashboardScreen(lockedRestaurantId: restaurantId)),
      ],
    );
  }
}

class _OpenSwitch extends ConsumerWidget {
  const _OpenSwitch({required this.restaurantId});

  final String restaurantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(restaurantProvider(restaurantId)).value;
    if (place == null) return const SizedBox.shrink();
    return SwitchListTile(
      title: Text(place.isOpen ? 'Open for orders' : 'Closed'),
      subtitle: const Text('Students can order only while the restaurant is open.'),
      value: place.isOpen,
      onChanged: (value) async {
        try {
          await ref.read(restaurantServiceProvider).setOpen(place.id, value);
        } catch (error) {
          if (context.mounted) AppSnack.show(context, friendlyDataError(error));
        }
      },
    );
  }
}
