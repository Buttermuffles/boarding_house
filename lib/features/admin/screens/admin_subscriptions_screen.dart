import 'package:flutter/material.dart';

class AdminSubscriptionsScreen extends StatelessWidget {
  final List<Map<String, dynamic>> subscriptions;
  final Future<void> Function(String, String) onStatusChanged;

  const AdminSubscriptionsScreen({
    super.key,
    required this.subscriptions,
    required this.onStatusChanged,
  });

  static const _statuses = ['active', 'cancelled', 'past_due', 'trialing', 'expired'];

  @override
  Widget build(BuildContext context) {
    if (subscriptions.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 120),
          Center(child: Text('No subscriptions found')),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: subscriptions.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final sub = subscriptions[i];
        final profile = (sub['profiles'] as Map<String, dynamic>?) ?? {};
        final plan = (sub['subscription_plans'] as Map<String, dynamic>?) ?? {};
        final status = (sub['status'] as String?) ?? 'active';

        return Card(
          child: ListTile(
            title: Text((profile['full_name'] as String?) ?? 'Unknown Landlord'),
            subtitle: Text('${(plan['name'] as String?) ?? 'Unknown'} · ${sub['billing_cycle'] ?? 'monthly'}'),
            trailing: DropdownButton<String>(
              value: status,
              items: _statuses
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (value) {
                if (value == null || value == status) return;
                onStatusChanged(sub['id'] as String, value);
              },
            ),
          ),
        );
      },
    );
  }
}
