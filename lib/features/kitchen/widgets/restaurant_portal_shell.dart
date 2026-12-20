import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../features/auth/widgets/portal_phone_notice.dart';
import '../../../models/user_role.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/catalog_provider.dart';

class PortalDestination {
  const PortalDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Wide rail, compact bottom bar. Shared by the kitchen and owner portals.
class RestaurantPortalShell extends ConsumerWidget {
  const RestaurantPortalShell({
    required this.navigationShell,
    required this.destinations,
    super.key,
  });

  final StatefulNavigationShell navigationShell;
  final List<PortalDestination> destinations;

  void _select(int index) {
    navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final restaurantId = user?.restaurantId;
    final place = restaurantId == null ? null : ref.watch(restaurantProvider(restaurantId)).value;
    final title = place?.name ?? 'Restaurant';
    final canScan = restaurantId != null &&
        (user?.role == UserRole.kitchen || user?.role == UserRole.owner);

    if (!kIsWeb) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: PortalPhoneNotice(
          onScan: canScan && user?.role == UserRole.kitchen
              ? () => context.push(AppRoutes.kitchenScan)
              : null,
        ),
      );
    }

    final rail = [
      for (final destination in destinations)
        NavigationRailDestination(
          icon: Icon(destination.icon),
          selectedIcon: Icon(destination.selectedIcon),
          label: Text(destination.label),
        ),
    ];
    final bar = [
      for (final destination in destinations)
        NavigationDestination(
          icon: Icon(destination.icon),
          selectedIcon: Icon(destination.selectedIcon),
          label: destination.label,
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 900;
        final appBar = AppBar(
          title: Text(title),
          actions: [
            if (canScan)
              IconButton(
                tooltip: 'Scan ticket',
                onPressed: () => context.push(AppRoutes.kitchenScan),
                icon: const Icon(Icons.qr_code_scanner_rounded),
              ),
            IconButton(
              tooltip: 'Sign out',
              onPressed: () => ref.read(authServiceProvider).signOut(),
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
        );
        if (wide) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: _select,
                  labelType: NavigationRailLabelType.all,
                  destinations: rail,
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: Column(
                    children: [
                      appBar,
                      Expanded(child: navigationShell),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        return Scaffold(
          appBar: appBar,
          body: navigationShell,
          bottomNavigationBar: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _select,
            destinations: bar,
          ),
        );
      },
    );
  }
}
