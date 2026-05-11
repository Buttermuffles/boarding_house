import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../data/repositories/payment_repository.dart';
import '../../../data/repositories/tenant_repository.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import '../../../shared/widgets/stat_card.dart';

class TenantDashboardScreen extends StatefulWidget {
  const TenantDashboardScreen({super.key});

  @override
  State<TenantDashboardScreen> createState() =>
      _TenantDashboardScreenState();
}

class _TenantDashboardScreenState extends State<TenantDashboardScreen> {
  final _paymentRepo = PaymentRepository();
  final _tenantRepo = TenantRepository();
  bool _loading = true;
  Map<String, dynamic>? _summary;

  @override
  void initState() {
    super.initState();
    _seedCache();
    _load();
  }

  Future<void> _seedCache() async {
    final auth = context.read<AuthCubit>().state as AuthAuthenticated;
    final tenant = await _tenantRepo.getTenantByUserId(auth.profile.id);
    if (tenant == null) return;

    final cached = await _paymentRepo.getCachedTenantBillingSummary(tenant.id);
    if (cached != null && mounted) {
      setState(() {
        _summary = cached;
        _loading = false;
      });
    }
  }

  Future<void> _load() async {
    setState(() => _loading = _summary == null);
    try {
      final auth = context.read<AuthCubit>().state as AuthAuthenticated;
      final tenant =
          await _tenantRepo.getTenantByUserId(auth.profile.id);
      if (tenant != null) {
        final summary = await _paymentRepo.getTenantBillingSummary(tenant.id);
        if (mounted) setState(() => _summary = summary);
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthCubit>().state as AuthAuthenticated;
    final firstName = auth.profile.fullName
        .split(' ')
        .firstWhere((part) => part.isNotEmpty, orElse: () => 'Tenant');

    return Scaffold(
      appBar: AppBar(
        title: Text('Hello, $firstName!'),
        automaticallyImplyLeading: false,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const DashboardSkeleton()
            : LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final gridCount = width >= 980 ? 4 : (width >= 640 ? 2 : 1);

                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_summary != null) ...[
                        GridView.count(
                          crossAxisCount: gridCount,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.4,
                          children: [
                            StatCard(
                              icon: Icons.pending_actions_rounded,
                              iconColor: AppColors.warning,
                              value: CurrencyFormatter.format(
                                  (_summary!['total_pending'] as num?)
                                          ?.toDouble() ??
                                      0),
                              label: 'Amount Due',
                            ),
                            StatCard(
                              icon: Icons.check_circle_rounded,
                              iconColor: AppColors.success,
                              value: CurrencyFormatter.format(
                                  (_summary!['total_paid'] as num?)
                                          ?.toDouble() ??
                                      0),
                              label: 'Paid This Month',
                            ),
                            StatCard(
                              icon: Icons.warning_rounded,
                              iconColor: AppColors.error,
                              value: CurrencyFormatter.format(
                                  (_summary!['total_overdue'] as num?)
                                          ?.toDouble() ??
                                      0),
                              label: 'Overdue',
                            ),
                            StatCard(
                              icon: Icons.receipt_long_rounded,
                              iconColor: AppColors.info,
                              value:
                                  _summary!['pending_count']?.toString() ?? '0',
                              label: 'Pending Bills',
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('My Room',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                            fontWeight: FontWeight.bold)),
                                const SizedBox(height: 8),
                                _InfoRow(
                                    label: 'Room',
                                    value: _summary!['room_number'] ??
                                        'Not assigned'),
                                _InfoRow(
                                    label: 'Monthly Rent',
                                    value: CurrencyFormatter.format(
                                        (_summary!['monthly_rent'] as num?)
                                                ?.toDouble() ??
                                            0)),
                              ],
                            ),
                          ),
                        ),
                      ] else
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Text('No billing info yet.'),
                          ),
                        ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color:
                        Theme.of(context).colorScheme.onSurfaceVariant,
                  )),
          Text(value,
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
