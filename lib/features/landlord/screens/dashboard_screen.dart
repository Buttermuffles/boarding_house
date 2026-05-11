import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../data/repositories/payment_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import '../../../shared/widgets/stat_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _repo = PaymentRepository();
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _seedCache();
    _load();
  }

  Future<void> _seedCache() async {
    final auth = context.read<AuthCubit>().state;
    if (auth is! AuthAuthenticated) return;

    final cached = await _repo.getCachedLandlordDashboard(auth.profile.id);
    if (cached != null && mounted) {
      setState(() {
        _data = cached;
        _loading = false;
      });
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = _data == null;
      _error = null;
    });
    try {
      final auth = context.read<AuthCubit>().state;
      if (auth is! AuthAuthenticated) return;
      final data = await _repo.getLandlordDashboard(auth.profile.id);
      if (mounted) setState(() => _data = data);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    final auth = authState is AuthAuthenticated ? authState : null;
    final theme = Theme.of(context);

    if (auth == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.card_membership_outlined),
            tooltip: 'Subscription',
            onPressed: () => context.push('/plans'),
          ),
        ],
      ),
      body: BlocListener<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthAuthenticated && _data == null && !_loading) {
            _load();
          }
        },
        child: RefreshIndicator(
          onRefresh: _load,
          child: _loading
            ? const DashboardSkeleton()
              : _error != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!),
                          TextButton(
                              onPressed: _load, child: const Text('Retry')),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final dashboardData = _data ?? const <String, dynamic>{};
                        final quickActionColumns = width < 340
                          ? 3
                          : width < 760
                            ? 4
                            : 6;
                        final quickActionWidth =
                          (width - (12 * (quickActionColumns - 1))) /
                            quickActionColumns;
                        final statCardWidth = (width - 12) / 2;
                        final statCardHeight = 140.0;
                        final statCardAspectRatio = statCardWidth / statCardHeight;
                        final statItems = [
                          StatCard(
                            label: 'Total Rooms',
                            value: '${dashboardData['total_rooms'] ?? 0}',
                            icon: Icons.meeting_room_rounded,
                            iconColor: AppColors.info,
                            onTap: () => context.go('/landlord/rooms'),
                          ),
                          StatCard(
                            label: 'Occupied',
                            value: '${dashboardData['occupied_rooms'] ?? 0}',
                            icon: Icons.people_rounded,
                            iconColor: AppColors.success,
                            onTap: () => context.go('/landlord/tenants'),
                          ),
                          StatCard(
                            label: 'Available',
                            value: '${dashboardData['available_rooms'] ?? 0}',
                            icon: Icons.door_front_door_rounded,
                            iconColor: AppColors.primary,
                          ),
                          StatCard(
                            label: 'Overdue Payments',
                            value: '${dashboardData['overdue_payments'] ?? 0}',
                            icon: Icons.warning_amber_rounded,
                            iconColor: AppColors.error,
                            onTap: () => context.go('/landlord/payments'),
                          ),
                        ];
                        final quickActions = [
                          _QuickActionItem(
                            label: 'Add Room',
                            icon: Icons.add_home_rounded,
                            color: AppColors.info,
                            onTap: () => context.go('/landlord/rooms'),
                          ),
                          _QuickActionItem(
                            label: 'Add Tenant',
                            icon: Icons.person_add_alt_1_rounded,
                            color: AppColors.success,
                            onTap: () => context.go('/landlord/tenants'),
                          ),
                          _QuickActionItem(
                            label: 'Record Pay',
                            icon: Icons.receipt_long_rounded,
                            color: AppColors.primary,
                            onTap: () => context.go('/landlord/payments'),
                          ),
                          _QuickActionItem(
                            label: 'Utility Bill',
                            icon: Icons.bolt_rounded,
                            color: AppColors.warning,
                            onTap: () =>
                                context.go('/landlord/utility-billing'),
                          ),
                          _QuickActionItem(
                            label: 'Notices',
                            icon: Icons.campaign_rounded,
                            color: AppColors.info,
                            onTap: () => context.go('/landlord/announcements'),
                          ),
                          _QuickActionItem(
                            label: 'Requests',
                            icon: Icons.build_circle_rounded,
                            color: AppColors.error,
                            onTap: () => context.go('/landlord/maintenance'),
                          ),
                          _QuickActionItem(
                            label: 'Reports',
                            icon: Icons.bar_chart_rounded,
                            color: AppColors.success,
                            onTap: () => context.go('/landlord/reports'),
                          ),
                          _QuickActionItem(
                            label: 'Settings',
                            icon: Icons.settings_rounded,
                            color: AppColors.primary,
                            onTap: () => context.go('/landlord/settings'),
                          ),
                        ];

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Welcome, ${auth.profile.fullName}",
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Here\'s your property overview',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 24),
                            Text('Quick Actions',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: quickActions
                                  .map(
                                    (action) => SizedBox(
                                      width: quickActionWidth,
                                      child: _QuickActionTile(item: action),
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: 24),
                            GridView.count(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: statCardAspectRatio,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              children: statItems,
                            ),
                            const SizedBox(height: 24),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('This Month\'s Revenue',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                                fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 12,
                                      runSpacing: 12,
                                      children: [
                                        _RevenueStat(
                                          label: 'Collected',
                                          value: dashboardData['revenue_collected']
                                                  ?.toDouble() ??
                                              0,
                                          color: AppColors.success,
                                          width: width < 520 ? width : (width - 48) / 3,
                                        ),
                                        _RevenueStat(
                                          label: 'Pending',
                                          value: dashboardData['revenue_pending']
                                                  ?.toDouble() ??
                                              0,
                                          color: AppColors.warning,
                                          width: width < 520 ? width : (width - 48) / 3,
                                        ),
                                        _RevenueStat(
                                          label: 'Overdue',
                                          value: dashboardData['revenue_overdue']
                                                  ?.toDouble() ??
                                              0,
                                          color: AppColors.error,
                                          width: width < 520 ? width : (width - 48) / 3,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
      ),
    ));
  }
}

class _RevenueStat extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  final double? width;

  const _RevenueStat(
      {required this.label,
      required this.value,
      required this.color,
      this.width});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: width ?? 120, maxWidth: width ?? 180),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            CurrencyFormatter.formatCompact(value),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              )),
        ],
      ),
    );
  }
}

class _QuickActionItem {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionItem({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}

class _QuickActionTile extends StatelessWidget {
  final _QuickActionItem item;

  const _QuickActionTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: item.onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: item.color,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(item.icon, color: Colors.white, size: 22),
            ),
            const SizedBox(height: 10),
            Text(
              item.label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
