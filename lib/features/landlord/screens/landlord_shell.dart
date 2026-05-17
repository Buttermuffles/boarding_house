import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/theme_toggle_button.dart';

class _NavItem {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String route;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.route,
  });
}

const _navItems = [
  _NavItem(
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard_rounded,
    route: '/landlord',
  ),
  _NavItem(
    label: 'Rooms',
    icon: Icons.meeting_room_outlined,
    selectedIcon: Icons.meeting_room_rounded,
    route: '/landlord/rooms',
  ),
  _NavItem(
    label: 'Tenants',
    icon: Icons.people_outlined,
    selectedIcon: Icons.people_rounded,
    route: '/landlord/tenants',
  ),
  _NavItem(
    label: 'Payments',
    icon: Icons.payments_outlined,
    selectedIcon: Icons.payments_rounded,
    route: '/landlord/payments',
  ),
  _NavItem(
    label: 'Utility',
    icon: Icons.bolt_outlined,
    selectedIcon: Icons.bolt_rounded,
    route: '/landlord/utility-billing',
  ),
  _NavItem(
    label: 'Notices',
    icon: Icons.campaign_outlined,
    selectedIcon: Icons.campaign_rounded,
    route: '/landlord/announcements',
  ),
  _NavItem(
    label: 'Requests',
    icon: Icons.build_outlined,
    selectedIcon: Icons.build_rounded,
    route: '/landlord/maintenance',
  ),
  _NavItem(
    label: 'Reports',
    icon: Icons.bar_chart_outlined,
    selectedIcon: Icons.bar_chart_rounded,
    route: '/landlord/reports',
  ),
  _NavItem(
    label: 'Settings',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings_rounded,
    route: '/landlord/settings',
  ),
];

class LandlordShell extends StatelessWidget {
  final Widget child;
  const LandlordShell({super.key, required this.child});

  String _selectedRoute(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final sorted = [..._navItems]
      ..sort((a, b) => b.route.length.compareTo(a.route.length));

    final matched = sorted.cast<_NavItem?>().firstWhere(
          (item) =>
              item != null &&
              (location == item.route || location.startsWith('${item.route}/')),
          orElse: () => null,
        );

    return matched?.route ?? '/landlord';
  }

  int _selectedIndex(BuildContext context) {
    final selectedRoute = _selectedRoute(context);
    final idx = _navItems.indexWhere((item) => item.route == selectedRoute);
    return idx < 0 ? 0 : idx;
  }

  void _onDestination(BuildContext context, int index) {
    context.go(_navItems[index].route);
  }

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Sign Out',
      message: 'Are you sure you want to sign out?',
      confirmLabel: 'Sign Out',
      destructive: true,
    );
    if (confirmed == true && context.mounted) {
      context.read<AuthCubit>().signOut();
      context.go('/login');
    }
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
    final mobilePrimaryItems = _navItems.take(4).toList();

    Widget constrainedChild(Widget child) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: child,
        ),
      );
    }

    if (ResponsiveLayout.isDesktop(context)) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(
              width: 300,
              child: NavigationDrawer(
                selectedIndex: selectedIndex,
                onDestinationSelected: (i) => _onDestination(context, i),
                children: [
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    child: Text('Boarding House',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold)),
                  ),
                  const Divider(),
                  ..._navItems.map((item) => NavigationDrawerDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selectedIcon),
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
                    leading: const Icon(Icons.logout),
                    title: const Text('Sign Out'),
                    onTap: () => _signOut(context),
                  ),
                ],
              ),
            ),
            const VerticalDivider(width: 1),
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

    if (ResponsiveLayout.isTablet(context)) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: selectedIndex,
              onDestinationSelected: (i) => _onDestination(context, i),
              labelType: NavigationRailLabelType.all,
              extended: MediaQuery.sizeOf(context).width >= 1040,
              trailing: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.logout),
                    onPressed: () => _signOut(context),
                    tooltip: 'Sign Out',
                  ),
                  const ThemeToggleButton(),
                ],
              ),
              destinations: _navItems
                  .map((item) => NavigationRailDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selectedIcon),
                        label: Text(item.label),
                      ))
                  .toList(),
            ),
            const VerticalDivider(width: 1),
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

    // Mobile
    final inMoreSection = selectedIndex >= mobilePrimaryItems.length;
    final mobileIndex = inMoreSection ? mobilePrimaryItems.length : selectedIndex;

    Future<void> showMoreSheet() {
      final extraItems = _navItems.skip(mobilePrimaryItems.length).toList();
      return showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) {
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...extraItems.map(
                  (item) => ListTile(
                    leading: Icon(item.icon),
                    title: Text(item.label),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      context.go(item.route);
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Sign Out'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _signOut(context);
                  },
                ),
              ],
            ),
          );
        },
      );
    }

    return Scaffold(
      body: child,
      floatingActionButton: const ThemeToggleButton(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: mobileIndex,
        onDestinationSelected: (i) {
          if (i == mobilePrimaryItems.length) {
            showMoreSheet();
            return;
          }
          _onDestination(context, i);
        },
        destinations: [
          ...mobilePrimaryItems
            .map((item) => NavigationDestination(
                  icon: Icon(item.icon),
                  selectedIcon: Icon(item.selectedIcon),
                  label: item.label,
                )),
          const NavigationDestination(
            icon: Icon(Icons.menu_rounded),
            selectedIcon: Icon(Icons.menu_open_rounded),
            label: 'More',
          ),
        ],
      ),
    );
  }
}
