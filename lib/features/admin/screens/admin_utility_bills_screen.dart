import 'package:flutter/material.dart';

class AdminUtilityBillsScreen extends StatelessWidget {
  final List<Map<String, dynamic>> utilityBills;

  const AdminUtilityBillsScreen({
    super.key,
    required this.utilityBills,
  });

  @override
  Widget build(BuildContext context) {
    if (utilityBills.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 120),
          Center(child: Text('No utility bills found')),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: utilityBills.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final bill = utilityBills[i];
        final total = (bill['total_amount'] as num?)?.toDouble() ?? 0.0;
        final status = (bill['status'] as String?) ?? 'unpaid';
        return Card(
          child: ListTile(
            title: Text('${bill['utility_type'] ?? 'Utility'} • ${bill['billing_month'] ?? ''}'),
            subtitle: Text('Tenant: ${bill['tenant_id'] ?? 'unknown'} • Room: ${bill['room_id'] ?? 'unknown'}'),
            trailing: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('₱${total.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(status, style: TextStyle(color: status == 'Paid' ? Colors.green : Colors.orange, fontSize: 12)),
              ],
            ),
          ),
        );
      },
    );
  }
}
