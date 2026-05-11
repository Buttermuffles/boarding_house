import 'package:flutter/material.dart';
import '../../data/models/utility_bill_model.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/theme/app_colors.dart';

class UtilityBillTile extends StatelessWidget {
  final UtilityBillModel bill;
  final VoidCallback? onTap;
  final Widget? trailing;

  const UtilityBillTile({
    super.key,
    required this.bill,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isElec = bill.isElectricity;
    final icon =
        isElec ? Icons.electric_bolt_rounded : Icons.water_drop_rounded;
    final color = isElec ? Colors.orange : Colors.blue;

    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: color.withOpacity(0.12),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        isElec ? 'Electricity' : 'Water',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        '${bill.billingMonth} · '
        '${bill.consumption.toStringAsFixed(2)} ${bill.unit}',
        style: theme.textTheme.bodySmall,
      ),
      trailing: trailing ??
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyFormatter.format(bill.totalAmount),
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: bill.paymentStatus == 'Paid'
                      ? AppColors.success.withOpacity(0.12)
                      : AppColors.warning.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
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
    );
  }
}
