import 'package:flutter/material.dart';
import '../../data/models/payment_model.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/theme/app_colors.dart';
import 'status_badge.dart';

class PaymentTile extends StatelessWidget {
  final PaymentModel payment;
  final VoidCallback? onTap;
  final Widget? trailing;

  const PaymentTile({
    super.key,
    required this.payment,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: AppColors.primary.withOpacity(0.12),
        child: Icon(
          _typeIcon(payment.paymentType),
          color: AppColors.primary,
          size: 20,
        ),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              payment.paymentType.toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          StatusBadge.fromPaymentStatus(payment.status),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(DateFormatter.billingMonthDisplay(payment.billingMonth)),
          Text(
            'Due: ${DateFormatter.toLong(payment.dueDate)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: payment.isOverdue
                  ? AppColors.error
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      trailing: trailing ??
          Text(
            CurrencyFormatter.format(payment.amount),
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
    );
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'electricity':
        return Icons.electric_bolt_rounded;
      case 'water':
        return Icons.water_drop_rounded;
      case 'deposit':
        return Icons.savings_rounded;
      default:
        return Icons.receipt_rounded;
    }
  }
}
