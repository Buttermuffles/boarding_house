import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../data/models/payment_model.dart';
import '../../../data/repositories/payment_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import 'payment_form_screen.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  final _repo = PaymentRepository();
  List<PaymentModel> _payments = [];
  bool _loading = true;
  String? _error;
  String? _statusFilter;
  String? _billingMonth;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final auth = context.read<AuthCubit>().state as AuthAuthenticated;
      final payments = await _repo.getPayments(
        landlordId: auth.profile.id,
        statusFilter: _statusFilter,
        billingMonth: _billingMonth,
      );
      if (mounted) setState(() => _payments = payments);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addPayment() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const PaymentFormScreen()),
    );
    if (result == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payments'),
        actions: [
          PopupMenuButton<String?>(
            icon: const Icon(Icons.filter_list_rounded),
            onSelected: (v) {
              setState(() => _statusFilter = v);
              _load();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: null, child: Text('All')),
              const PopupMenuItem(value: 'Paid', child: Text('Paid')),
              const PopupMenuItem(
                  value: 'Pending', child: Text('Pending')),
              const PopupMenuItem(
                  value: 'Overdue', child: Text('Overdue')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPayment,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Record Payment'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const ListPageSkeleton()
            : _error != null
                ? Center(child: Text(_error!))
                : _payments.isEmpty
                    ? EmptyStateWidget(
                        icon: Icons.payments_outlined,
                        title: 'No payments yet',
                        action: FilledButton.icon(
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Record Payment'),
                          onPressed: _addPayment,
                        ),
                      )
                    : Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 900),
                          child: ListView.separated(
                            padding:
                                const EdgeInsets.fromLTRB(16, 8, 16, 80),
                            itemCount: _payments.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, i) =>
                                _PaymentTile(payment: _payments[i],
                                  onRefresh: _load),
                          ),
                        ),
                      ),
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  final PaymentModel payment;
  final VoidCallback onRefresh;

  const _PaymentTile({required this.payment, required this.onRefresh});

  Future<void> _markPaid(BuildContext context) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
          builder: (_) => PaymentFormScreen(payment: payment)),
    );
    if (result == true) onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Row(
          children: [
            Expanded(
              child: Text(
                payment.tenantId, // ideally joined with tenant name
                style: const TextStyle(fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            StatusBadge.fromPaymentStatus(payment.status),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                '${payment.paymentType} · ${DateFormatter.billingMonthDisplay(payment.billingMonth)}',
                style: theme.textTheme.bodySmall),
            Text('Due: ${DateFormatter.toLong(payment.dueDate)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: payment.isOverdue
                      ? AppColors.error
                      : theme.colorScheme.onSurfaceVariant,
                )),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              CurrencyFormatter.format(payment.amount),
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (!payment.isPaid)
              TextButton(
                style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                onPressed: () => _markPaid(context),
                child: const Text('Mark Paid'),
              ),
          ],
        ),
      ),
    );
  }
}
