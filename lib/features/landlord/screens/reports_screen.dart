import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../features/subscription/cubit/subscription_cubit.dart';
import '../../../data/repositories/payment_repository.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/feature_gate_widget.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import '../../../shared/widgets/stat_card.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _repo = PaymentRepository();
  bool _loading = true;
  Map<String, dynamic>? _dashboard;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final auth = context.read<AuthCubit>().state as AuthAuthenticated;
      final data =
          await _repo.getLandlordDashboard(auth.profile.id);
      if (mounted) setState(() => _dashboard = data);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthCubit>().state;

    return BlocProvider(
      create: (_) {
        final cubit = SubscriptionCubit();
        if (auth is AuthAuthenticated && auth.profile.role == 'landlord') {
          cubit.load(auth.profile.id);
        }
        return cubit;
      },
      child: BlocBuilder<SubscriptionCubit, SubscriptionState>(
        builder: (context, state) {
          if (state is SubscriptionInitial || state is SubscriptionLoading) {
            return Scaffold(
              appBar: AppBar(title: const Text('Reports')),
              body: const ReportsSkeleton(),
            );
          }

          final hasAccess = state is SubscriptionLoaded &&
              state.subscription.hasFeature('reports');

          return FeatureGateWidget(
            hasAccess: hasAccess,
            featureName: 'Reports & Analytics',
            requiredPlan: 'Pro',
            child: Scaffold(
              appBar: AppBar(title: const Text('Reports')),
              body: _loading
                  ? const ReportsSkeleton()
                  : _buildContent(),
            ),
          );
        },
      ),
    );
  }

  Widget _buildContent() {
    if (_dashboard == null) {
      return const Center(child: Text('No data available'));
    }

    final collected =
        (_dashboard!['total_collected'] as num?)?.toDouble() ?? 0;
    final pending =
        (_dashboard!['total_pending'] as num?)?.toDouble() ?? 0;
    final overdue =
        (_dashboard!['total_overdue'] as num?)?.toDouble() ?? 0;
    final total = collected + pending + overdue;

    return RefreshIndicator(
      onRefresh: _load,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final gridCount = width >= 980 ? 3 : (width >= 640 ? 2 : 1);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Revenue Overview',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: gridCount,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.4,
                children: [
                  StatCard(
                    icon: Icons.check_circle_rounded,
                    iconColor: AppColors.success,
                    value: CurrencyFormatter.formatCompact(collected),
                    label: 'Collected',
                  ),
                  StatCard(
                    icon: Icons.schedule_rounded,
                    iconColor: AppColors.warning,
                    value: CurrencyFormatter.formatCompact(pending),
                    label: 'Pending',
                  ),
                  StatCard(
                    icon: Icons.warning_rounded,
                    iconColor: AppColors.error,
                    value: CurrencyFormatter.formatCompact(overdue),
                    label: 'Overdue',
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (total > 0) ...[
                Text('Collection Rate',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        )),
                const SizedBox(height: 16),
                SizedBox(
                  height: 200,
                  child: PieChart(
                    PieChartData(
                      sections: [
                        PieChartSectionData(
                          value: collected,
                          color: AppColors.success,
                          title: collected > 0
                              ? '${(collected / total * 100).toStringAsFixed(1)}%'
                              : '',
                          radius: 80,
                        ),
                        PieChartSectionData(
                          value: pending,
                          color: AppColors.warning,
                          title: pending > 0
                              ? '${(pending / total * 100).toStringAsFixed(1)}%'
                              : '',
                          radius: 80,
                        ),
                        PieChartSectionData(
                          value: overdue,
                          color: AppColors.error,
                          title: overdue > 0
                              ? '${(overdue / total * 100).toStringAsFixed(1)}%'
                              : '',
                          radius: 80,
                        ),
                      ],
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    _Legend(color: AppColors.success, label: 'Collected'),
                    _Legend(color: AppColors.warning, label: 'Pending'),
                    _Legend(color: AppColors.error, label: 'Overdue'),
                  ],
                ),
              ],
              const SizedBox(height: 24),
              _SummaryRow(
                  label: 'Total Rooms',
                  value: _dashboard!['total_rooms']?.toString() ?? '0'),
              _SummaryRow(
                  label: 'Occupied',
                  value: _dashboard!['occupied_rooms']?.toString() ?? '0'),
              _SummaryRow(
                  label: 'Available',
                  value: _dashboard!['available_rooms']?.toString() ?? '0'),
              _SummaryRow(
                  label: 'Active Tenants',
                  value: _dashboard!['active_tenants']?.toString() ?? '0'),
              _SummaryRow(
                  label: 'Total Revenue',
                  value: CurrencyFormatter.format(total)),
            ],
          );
        },
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
            width: 12, height: 12, color: color,
            decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          Text(value,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
