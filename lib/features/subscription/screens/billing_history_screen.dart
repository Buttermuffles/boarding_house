import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';

class BillingHistoryScreen extends StatelessWidget {
  const BillingHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Placeholder — subscription invoices data would be fetched via cubit
    return Scaffold(
      appBar: AppBar(title: const Text('Billing History')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _InvoiceTile(
            invoiceNo: 'INV-2025-001',
            period: 'January 2025',
            amount: 499,
            status: 'Paid',
            paidDate: DateTime(2025, 1, 1),
          ),
        ],
      ),
    );
  }
}

class _InvoiceTile extends StatelessWidget {
  final String invoiceNo;
  final String period;
  final double amount;
  final String status;
  final DateTime? paidDate;

  const _InvoiceTile({
    required this.invoiceNo,
    required this.period,
    required this.amount,
    required this.status,
    this.paidDate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPaid = status == 'Paid';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.receipt_long_rounded,
              color: AppColors.primary),
        ),
        title: Text(invoiceNo,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(period, style: theme.textTheme.bodySmall),
            if (paidDate != null)
              Text('Paid: ${DateFormatter.toLong(paidDate!)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  )),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              CurrencyFormatter.format(amount),
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isPaid
                    ? AppColors.success.withOpacity(0.12)
                    : AppColors.warning.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                status,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: isPaid ? AppColors.success : AppColors.warning,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
