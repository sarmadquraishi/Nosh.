import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../widgets/restaurant_portal_shell.dart';

class KitchenPortalShell extends StatelessWidget {
  const KitchenPortalShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return RestaurantPortalShell(
      navigationShell: navigationShell,
      destinations: const [
        PortalDestination(
          label: 'Orders',
          icon: Icons.view_column_outlined,
          selectedIcon: Icons.view_column_rounded,
        ),
        PortalDestination(
          label: 'Scheduled',
          icon: Icons.schedule_outlined,
          selectedIcon: Icons.schedule_rounded,
        ),
        PortalDestination(
          label: 'History',
          icon: Icons.history_outlined,
          selectedIcon: Icons.history_rounded,
        ),
        PortalDestination(
          label: 'Menu',
          icon: Icons.restaurant_menu_outlined,
          selectedIcon: Icons.restaurant_menu_rounded,
        ),
      ],
    );
  }
}
