import 'package:flutter/material.dart';
import '../../../shared/widgets/stat_card.dart';

class AdminOverviewScreen extends StatelessWidget {
  final Map<String, dynamic> summary;
  final ValueChanged<int> onSelect;

  const AdminOverviewScreen({
    super.key,
    required this.summary,
    required this.onSelect,
  });

  String _formatCurrency(dynamic amount) {
    final value = (amount as num?)?.toDouble() ?? 0.0;
    return '₱${value.toStringAsFixed(2)}';
  }

  Widget _buildInfoChip(BuildContext context, String label, String value) {
    return Chip(
      label: Text('$label: $value'),
      backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.08),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalLandlords = summary['totalLandlords'] as int? ?? 0;
    final totalTenants = summary['totalTenants'] as int? ?? 0;
    final totalSubscriptions = summary['totalSubscriptions'] as int? ?? 0;
    final activeSubscriptions = summary['activeSubscriptions'] as int? ?? 0;
    final totalRooms = summary['totalRooms'] as int? ?? 0;
    final occupiedRooms = summary['occupiedRooms'] as int? ?? 0;
    final totalRevenue = summary['totalRevenue'];
    final outstandingBalance = summary['outstandingBalance'];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width >= 360 ? 2 : 1;

        final cards = [
          StatCard(
            label: 'Landlords',
            value: totalLandlords.toString(),
            icon: Icons.house,
            subtitle: 'Total registered landlords',
            onTap: () => onSelect(1),
          ),
          StatCard(
            label: 'Tenants',
            value: totalTenants.toString(),
            icon: Icons.people,
            subtitle: 'Total registered tenants',
            onTap: () => onSelect(2),
          ),
          StatCard(
            label: 'Subscriptions',
            value: '$activeSubscriptions / $totalSubscriptions',
            icon: Icons.subscriptions,
            subtitle: 'Active / total plans',
            onTap: () => onSelect(3),
          ),
          StatCard(
            label: 'Revenue collected',
            value: _formatCurrency(totalRevenue),
            icon: Icons.attach_money,
            subtitle: 'Paid payments total',
            onTap: () => onSelect(4),
          ),
          StatCard(
            label: 'Outstanding balance',
            value: _formatCurrency(outstandingBalance),
            icon: Icons.pending,
            iconColor: Colors.orange,
            subtitle: 'Pending / overdue amount',
            onTap: () => onSelect(4),
          ),
          StatCard(
            label: 'Rooms',
            value: '$occupiedRooms / $totalRooms',
            icon: Icons.meeting_room,
            subtitle: 'Occupied / total rooms',
          ),
        ];

        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: cards.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: width >= 640 ? 200 : 220,
                  ),
                  itemBuilder: (_, index) => cards[index],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quick insights',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _buildInfoChip(context, 'Tenants', totalTenants.toString()),
                        _buildInfoChip(context, 'Active plans', activeSubscriptions.toString()),
                        _buildInfoChip(context, 'Rooms', '$occupiedRooms/$totalRooms'),
                        _buildInfoChip(context, 'Outstanding', _formatCurrency(outstandingBalance)),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
