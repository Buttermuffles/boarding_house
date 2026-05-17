import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../shared/widgets/theme_toggle_button.dart';

class TenantShell extends StatelessWidget {
  final Widget child;
  const TenantShell({super.key, required this.child});

  static const _items = [
    NavigationItem(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard_rounded),
      label: 'Dashboard',
      route: '/tenant',
    ),
    NavigationItem(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long_rounded),
      label: 'Billing',
      route: '/tenant/billing',
    ),
    NavigationItem(
      icon: Icon(Icons.build_outlined),
      selectedIcon: Icon(Icons.build_rounded),
      label: 'Requests',
      route: '/tenant/requests',
    ),
    NavigationItem(
      icon: Icon(Icons.campaign_outlined),
      selectedIcon: Icon(Icons.campaign_rounded),
      label: 'Announcements',
      route: '/tenant/announcements',
    ),
    NavigationItem(
      icon: Icon(Icons.person_outlined),
      selectedIcon: Icon(Icons.person_rounded),
      label: 'Profile',
      route: '/tenant/profile',
    ),
  ];

  int _selectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final sorted = [..._items]
      ..sort((a, b) => b.route.length.compareTo(a.route.length));
    final matched = sorted.cast<NavigationItem?>().firstWhere(
          (item) =>
              item != null &&
              (location == item.route || location.startsWith('${item.route}/')),
          orElse: () => null,
        );
    final i = _items.indexWhere((item) => item.route == matched?.route);
    return i < 0 ? 0 : i;
  }

  void _navigate(BuildContext context, int index) {
    context.go(_items[index].route);
  }

  void _signOut(BuildContext context) {
    context.read<AuthCubit>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    if (authState is! AuthAuthenticated) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final selectedIndex = _selectedIndex(context);
    final isMobile = ResponsiveLayout.isMobile(context);
    final isTablet = ResponsiveLayout.isTablet(context);

    Widget constrainedChild(Widget child) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: child,
        ),
      );
    }

    if (isMobile) {
      return Scaffold(
        body: child,
        floatingActionButton: const ThemeToggleButton(),
        bottomNavigationBar: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: (i) => _navigate(context, i),
          destinations: _items
              .map((item) => NavigationDestination(
                    icon: item.icon,
                    selectedIcon: item.selectedIcon,
                    label: item.label,
                  ))
              .toList(),
        ),
      );
    }

    if (isTablet) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: selectedIndex,
              onDestinationSelected: (i) => _navigate(context, i),
              labelType: NavigationRailLabelType.selected,
              destinations: _items
                  .map((item) => NavigationRailDestination(
                        icon: item.icon,
                        selectedIcon: item.selectedIcon,
                        label: Text(item.label),
                      ))
                  .toList(),
              trailing: Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.logout_rounded),
                          tooltip: 'Sign Out',
                          onPressed: () => _signOut(context),
                        ),
                        const ThemeToggleButton(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: constrainedChild(child),
              ),
            ),
          ],
        ),
      );
    }

    // Desktop
    return Scaffold(
      body: Row(
        children: [
          SizedBox(
            width: 240,
            child: NavigationDrawer(
              selectedIndex: selectedIndex,
              onDestinationSelected: (i) => _navigate(context, i),
              children: [
                const SizedBox(height: 16),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text('Tenant Portal',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          )),
                ),
                const Divider(),
                ..._items.map((item) => NavigationDrawerDestination(
                      icon: item.icon,
                      selectedIcon: item.selectedIcon,
                      label: Text(item.label),
                    )),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.brightness_6_rounded),
                  title: const Text('Toggle Theme'),
                  trailing: const ThemeToggleButton(),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.logout_rounded),
                  title: const Text('Sign Out'),
                  onTap: () => _signOut(context),
                ),
              ],
            ),
          ),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: constrainedChild(child),
            ),
          ),
        ],
      ),
    );
  }
}

class NavigationItem {
  final Widget icon;
  final Widget selectedIcon;
  final String label;
  final String route;
  const NavigationItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.route,
  });
}
