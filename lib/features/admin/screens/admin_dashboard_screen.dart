import 'package:flutter/material.dart';

import '../../../data/repositories/admin_repository.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  final _repo = AdminRepository();

  late TabController _tabController;
  bool _loading = true;
  List<Map<String, dynamic>> _landlords = [];
  List<Map<String, dynamic>> _tenants = [];
  List<Map<String, dynamic>> _subs = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final landlords = await _repo.getLandlords();
      final tenants = await _repo.getTenants();
      final subs = await _repo.getLandlordSubscriptions();
      if (!mounted) return;
      setState(() {
        _landlords = landlords;
        _tenants = tenants;
        _subs = subs;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleUser(Map<String, dynamic> user, bool value) async {
    await _repo.setProfileActive(userId: user['id'] as String, isActive: value);
    await _load();
  }

  Future<void> _changeSubStatus(String subId, String status) async {
    await _repo.setSubscriptionStatus(subscriptionId: subId, status: status);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Landlords'),
            Tab(text: 'Tenants'),
            Tab(text: 'Subscriptions'),
          ],
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: TabBarView(
              controller: _tabController,
              children: [
                _UsersList(
                  users: _landlords,
                  onChanged: _toggleUser,
                ),
                _UsersList(
                  users: _tenants,
                  onChanged: _toggleUser,
                ),
                _SubscriptionsList(
                  subscriptions: _subs,
                  onStatusChanged: _changeSubStatus,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _UsersList extends StatelessWidget {
  const _UsersList({
    required this.users,
    required this.onChanged,
  });

  final List<Map<String, dynamic>> users;
  final Future<void> Function(Map<String, dynamic>, bool) onChanged;

  @override
  Widget build(BuildContext context) {
    if (users.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 120),
          Center(child: Text('No accounts found')),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: users.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final user = users[i];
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

class _SubscriptionsList extends StatelessWidget {
  const _SubscriptionsList({
    required this.subscriptions,
    required this.onStatusChanged,
  });

  final List<Map<String, dynamic>> subscriptions;
  final Future<void> Function(String, String) onStatusChanged;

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
            subtitle: Text('Plan: ${(plan['name'] as String?) ?? 'Unknown'}'),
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
