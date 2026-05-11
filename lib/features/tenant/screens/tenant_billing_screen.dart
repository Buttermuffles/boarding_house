import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../data/models/payment_model.dart';
import '../../../data/models/utility_bill_model.dart';
import '../../../data/repositories/payment_repository.dart';
import '../../../data/repositories/utility_bill_repository.dart';
import '../../../data/repositories/tenant_repository.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/loading_skeleton.dart';

class TenantBillingScreen extends StatefulWidget {
  const TenantBillingScreen({super.key});

  @override
  State<TenantBillingScreen> createState() => _TenantBillingScreenState();
}

class _TenantBillingScreenState extends State<TenantBillingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _paymentRepo = PaymentRepository();
  final _utilityRepo = UtilityBillRepository();
  final _tenantRepo = TenantRepository();

  List<PaymentModel> _payments = [];
  List<UtilityBillModel> _bills = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final auth = context.read<AuthCubit>().state as AuthAuthenticated;
      final tenant = await _tenantRepo.getTenantByUserId(auth.profile.id);
      if (tenant == null) return;

      final payments =
          await _paymentRepo.getTenantPayments(tenantId: tenant.id);
      final bills =
          await _utilityRepo.getTenantBills(tenantId: tenant.id);

      if (mounted) {
        setState(() {
          _payments = payments;
          _bills = bills;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Billing'),
        automaticallyImplyLeading: false,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Payments'),
            Tab(text: 'Utilities'),
          ],
        ),
      ),
      body: _loading
          ? const ListPageSkeleton()
          : TabBarView(
              controller: _tabController,
              children: [
                _buildPayments(),
                _buildUtilities(),
              ],
            ),
    );
  }

  Widget _buildPayments() {
    if (_payments.isEmpty) {
      return const EmptyStateWidget(
          icon: Icons.receipt_outlined, title: 'No payments yet');
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _payments.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) => _PaymentCard(payment: _payments[i]),
          ),
        ),
      ),
    );
  }

  Widget _buildUtilities() {
    if (_bills.isEmpty) {
      return const EmptyStateWidget(
          icon: Icons.electric_meter_outlined,
          title: 'No utility bills yet');
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _bills.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) => _UtilityBillCard(bill: _bills[i]),
          ),
        ),
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  final PaymentModel payment;
  const _PaymentCard({required this.payment});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withOpacity(0.12),
          child: const Icon(Icons.receipt_rounded,
              color: AppColors.primary),
        ),
        title: Text(payment.paymentType.toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(DateFormatter.billingMonthDisplay(payment.billingMonth)),
            Text('Due: ${DateFormatter.toLong(payment.dueDate)}',
                style: theme.textTheme.bodySmall?.copyWith(
                    color: payment.isOverdue
                        ? AppColors.error
                        : theme.colorScheme.onSurfaceVariant)),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(CurrencyFormatter.format(payment.amount),
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
            StatusBadge.fromPaymentStatus(payment.status),
          ],
        ),
      ),
    );
  }
}

class _UtilityBillCard extends StatelessWidget {
  final UtilityBillModel bill;
  const _UtilityBillCard({required this.bill});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isElec = bill.isElectricity;
    final icon = isElec
        ? Icons.electric_bolt_rounded
        : Icons.water_drop_rounded;
    final color = isElec ? Colors.orange : Colors.blue;

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.12),
          child: Icon(icon, color: color),
        ),
        title: Text(
            isElec ? 'Electricity' : 'Water',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
            '${bill.billingMonth} · ${bill.consumption.toStringAsFixed(2)} ${bill.unit}'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(CurrencyFormatter.format(bill.totalAmount),
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: bill.paymentStatus == 'Paid'
                    ? AppColors.success.withOpacity(0.12)
                    : AppColors.warning.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                bill.paymentStatus ?? 'Pending',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: bill.paymentStatus == 'Paid'
                      ? AppColors.success
                      : AppColors.warning,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
