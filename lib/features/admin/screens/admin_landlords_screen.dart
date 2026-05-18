import 'package:flutter/material.dart';

class AdminLandlordsScreen extends StatelessWidget {
  final List<Map<String, dynamic>> landlords;
  final Future<void> Function(Map<String, dynamic>, bool) onChanged;

  const AdminLandlordsScreen({
    super.key,
    required this.landlords,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (landlords.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 120),
          Center(child: Text('No landlords found')),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: landlords.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final user = landlords[i];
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
