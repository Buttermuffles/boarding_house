import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubit/subscription_cubit.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/models/subscription_plan_model.dart';
import '../../../shared/widgets/loading_skeleton.dart';

class PlanSelectionScreen extends StatelessWidget {
  const PlanSelectionScreen({super.key});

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
      child: Scaffold(
        appBar: AppBar(title: const Text('Subscription Plans')),
        body: BlocBuilder<SubscriptionCubit, SubscriptionState>(
          builder: (context, state) {
            if (state is SubscriptionInitial || state is SubscriptionLoading) {
              return const PlanSelectionSkeleton();
            }
            if (state is SubscriptionError) {
              return Center(child: Text(state.message));
            }
            if (state is SubscriptionLoaded) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Choose a Plan',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Current plan: ${state.subscription.plan?.name ?? 'Basic'}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 24),
                  ...state.plans
                      .map((p) => _PlanCard(
                            plan: p,
                            isCurrent: state.subscription.planId == p.id,
                          )),
                ],
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final SubscriptionPlanModel plan;
  final bool isCurrent;

  const _PlanCard({required this.plan, required this.isCurrent});

  Color _planColor() {
    switch (plan.slug) {
      case 'pro':
        return AppColors.primary;
      case 'enterprise':
        return AppColors.planEnterprise;
      default:
        return AppColors.planBasic;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _planColor();

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isCurrent ? color : Colors.transparent,
          width: 2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    plan.name,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                if (isCurrent)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Current',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  plan.isFree
                      ? 'Free'
                      : CurrencyFormatter.format(plan.priceMonthly),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                if (!plan.isFree) ...[
                  const SizedBox(width: 4),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '/month',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            _featureRow(
              'Up to ${plan.maxRooms ?? 'Unlimited'} rooms',
                true,
                theme),
            _featureRow(
              'Up to ${plan.maxTenants ?? 'Unlimited'} tenants',
                true,
                theme),
            _featureRow('Utility Billing', plan.hasUtilityBilling, theme),
            _featureRow('Reports & Analytics', plan.hasReports, theme),
            _featureRow('PDF Statement of Account', plan.hasPdfSoa, theme),
            _featureRow('Multi-Property', plan.hasMultiProperty, theme),
            const SizedBox(height: 16),
            if (!isCurrent)
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: color),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text(
                              'Plan upgrades coming soon via PayMongo.')),
                    );
                  },
                  child: Text(
                    plan.isFree ? 'Downgrade to Free' : 'Upgrade to ${plan.name}',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _featureRow(String label, bool enabled, ThemeData theme) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(
              enabled ? Icons.check_circle_rounded : Icons.cancel_rounded,
              size: 20,
              color: enabled ? AppColors.success : theme.colorScheme.outline,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: enabled
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.outline,
              ),
            ),
          ],
        ),
      );
}
