import 'package:flutter/material.dart';

class AdminTenantsScreen extends StatelessWidget {
  final List<Map<String, dynamic>> tenants;
  final Future<void> Function(Map<String, dynamic>, bool) onChanged;

  const AdminTenantsScreen({
    super.key,
    required this.tenants,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (tenants.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 120),
          Center(child: Text('No tenants found')),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: tenants.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final user = tenants[i];
        final isActive = user['is_active'] as bool? ?? true;
        return Card(
          child: ListTile(
            title: Text((user['full_name'] as String?) ?? 'Unnamed'),
            subtitle: Text('ID: ${user['id']}'),
            trailing: Switch(
              value: isActive,
              onChanged: (value) => onChanged(user, value),
            ),
          ),
        );
      },
    );
  }
}
