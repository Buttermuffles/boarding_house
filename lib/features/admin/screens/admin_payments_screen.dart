import 'package:flutter/material.dart';

class AdminPaymentsScreen extends StatelessWidget {
  final List<Map<String, dynamic>> payments;

  const AdminPaymentsScreen({
    super.key,
    required this.payments,
  });

  @override
  Widget build(BuildContext context) {
    if (payments.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 120),
          Center(child: Text('No payments found')),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: payments.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final payment = payments[i];
        final amountPaid = (payment['amount_paid'] as num?)?.toDouble() ?? 0.0;
        final status = (payment['status'] as String?) ?? 'pending';
        return Card(
          child: ListTile(
            title: Text('${payment['payment_type'] ?? 'Payment'} • ${payment['billing_month'] ?? ''}'),
            subtitle: Text('Tenant: ${payment['tenant_id'] ?? 'unknown'} • Due: ${payment['due_date'] ?? 'n/a'}'),
            trailing: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('₱${amountPaid.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(status, style: TextStyle(color: status == 'paid' ? Colors.green : Colors.orange, fontSize: 12)),
              ],
            ),
          ),
        );
      },
    );
  }
}
