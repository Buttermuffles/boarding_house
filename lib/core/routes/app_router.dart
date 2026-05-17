import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/cubit/auth_cubit.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/subscription/screens/plan_selection_screen.dart';
import '../../features/subscription/screens/billing_history_screen.dart';
import '../../features/landlord/screens/landlord_shell.dart';
import '../../features/landlord/screens/dashboard_screen.dart';
import '../../features/landlord/screens/rooms_screen.dart';
import '../../features/landlord/screens/tenants_screen.dart';
import '../../features/landlord/screens/payments_screen.dart';
import '../../features/landlord/screens/utility_billing_screen.dart';
import '../../features/landlord/screens/announcements_screen.dart';
import '../../features/landlord/screens/maintenance_screen.dart';
import '../../features/landlord/screens/reports_screen.dart';
import '../../features/landlord/screens/landlord_settings_screen.dart';
import '../../features/tenant/screens/tenant_shell.dart';
import '../../features/tenant/screens/tenant_dashboard_screen.dart';
import '../../features/tenant/screens/tenant_billing_screen.dart';
import '../../features/tenant/screens/tenant_requests_screen.dart';
import '../../features/tenant/screens/tenant_announcements_screen.dart';
import '../../features/tenant/screens/tenant_profile_screen.dart';
import '../../features/admin/screens/admin_shell.dart';
import '../../features/admin/screens/admin_dashboard_screen.dart';

class AppRouter {
  static final _rootNavigatorKey = GlobalKey<NavigatorState>();
  static final _landlordShellKey =
      GlobalKey<NavigatorState>(debugLabel: 'landlord');
  static final _tenantShellKey =
      GlobalKey<NavigatorState>(debugLabel: 'tenant');
    static final _adminShellKey =
      GlobalKey<NavigatorState>(debugLabel: 'admin');

  static GoRouter router(AuthCubit authCubit) => GoRouter(
        navigatorKey: _rootNavigatorKey,
        initialLocation: '/login',
        refreshListenable: _AuthRouterRefresh(authCubit.stream),
        redirect: (_, state) {
          final authState = authCubit.state;
          final loggedIn = authState is AuthAuthenticated;
          final onAuthPage = state.matchedLocation.startsWith('/login') ||
              state.matchedLocation.startsWith('/register') ||
              state.matchedLocation.startsWith('/forgot-password');

          if (!loggedIn && !onAuthPage) return '/login';
          if (loggedIn && onAuthPage) {
            final role = authState.profile.role;
            if (role == 'superadmin') return '/admin';
            return role == 'landlord' ? '/landlord' : '/tenant';
          }

          if (loggedIn) {
            final role = authState.profile.role;
            final path = state.matchedLocation;
            if (role == 'superadmin' && !path.startsWith('/admin')) return '/admin';
            if (role == 'landlord' && path.startsWith('/admin')) return '/landlord';
            if (role == 'tenant' && path.startsWith('/admin')) return '/tenant';
          }

          return null;
        },
        routes: [
          // ── Auth ──────────────────────────────────────────────────────────
          GoRoute(
            path: '/login',
            name: 'login',
            builder: (_, __) => const LoginScreen(),
          ),
          GoRoute(
            path: '/register',
            name: 'register',
            builder: (_, __) => const RegisterScreen(),
          ),
          GoRoute(
            path: '/forgot-password',
            name: 'forgot-password',
            builder: (_, __) => const ForgotPasswordScreen(),
          ),

          // ── Subscription (modal) ─────────────────────────────────────────
          GoRoute(
            path: '/plans',
            name: 'plans',
            builder: (_, __) => const PlanSelectionScreen(),
          ),
          GoRoute(
            path: '/billing-history',
            name: 'billing-history',
            builder: (_, __) => const BillingHistoryScreen(),
          ),

          // ── Superadmin Shell ─────────────────────────────────────────────
          ShellRoute(
            navigatorKey: _adminShellKey,
            builder: (_, __, child) => AdminShell(child: child),
            routes: [
              GoRoute(
                path: '/admin',
                name: 'admin-dashboard',
                builder: (_, __) => const AdminDashboardScreen(),
              ),
            ],
          ),

          // ── Landlord Shell ───────────────────────────────────────────────
          ShellRoute(
            navigatorKey: _landlordShellKey,
            builder: (_, __, child) => LandlordShell(child: child),
            routes: [
              GoRoute(
                path: '/landlord',
                name: 'landlord-dashboard',
                builder: (_, __) => const DashboardScreen(),
              ),
              GoRoute(
                path: '/landlord/rooms',
                name: 'rooms',
                builder: (_, __) => const RoomsScreen(),
              ),
              GoRoute(
                path: '/landlord/tenants',
                name: 'tenants',
                builder: (_, __) => const TenantsScreen(),
              ),
              GoRoute(
                path: '/landlord/payments',
                name: 'payments',
                builder: (_, __) => const PaymentsScreen(),
              ),
              GoRoute(
                path: '/landlord/utility-billing',
                name: 'utility-billing',
                builder: (_, __) => const UtilityBillingScreen(),
              ),
              GoRoute(
                path: '/landlord/announcements',
                name: 'announcements',
                builder: (_, __) => const AnnouncementsScreen(),
              ),
              GoRoute(
                path: '/landlord/maintenance',
                name: 'maintenance',
                builder: (_, __) => const MaintenanceScreen(),
              ),
              GoRoute(
                path: '/landlord/reports',
                name: 'reports',
                builder: (_, __) => const ReportsScreen(),
              ),
              GoRoute(
                path: '/landlord/settings',
                name: 'landlord-settings',
                builder: (_, __) => const LandlordSettingsScreen(),
              ),
            ],
          ),

          // ── Tenant Shell ─────────────────────────────────────────────────
          ShellRoute(
            navigatorKey: _tenantShellKey,
            builder: (_, __, child) => TenantShell(child: child),
            routes: [
              GoRoute(
                path: '/tenant',
                name: 'tenant-dashboard',
                builder: (_, __) => const TenantDashboardScreen(),
              ),
              GoRoute(
                path: '/tenant/billing',
                name: 'tenant-billing',
                builder: (_, __) => const TenantBillingScreen(),
              ),
              GoRoute(
                path: '/tenant/requests',
                name: 'tenant-requests',
                builder: (_, __) => const TenantRequestsScreen(),
              ),
              GoRoute(
                path: '/tenant/announcements',
                name: 'tenant-announcements',
                builder: (_, __) => const TenantAnnouncementsScreen(),
              ),
              GoRoute(
                path: '/tenant/profile',
                name: 'tenant-profile',
                builder: (_, __) => const TenantProfileScreen(),
              ),
            ],
          ),
        ],
      );
}

class _AuthRouterRefresh extends ChangeNotifier {
  _AuthRouterRefresh(Stream<AuthState> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<AuthState> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
