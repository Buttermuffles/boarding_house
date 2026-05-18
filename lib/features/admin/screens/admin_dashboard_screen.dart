import 'package:flutter/material.dart';

import '../../../data/repositories/admin_repository.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import 'admin_accounts_screen.dart';
import 'admin_landlords_screen.dart';
import 'admin_overview_screen.dart';
import 'admin_payments_screen.dart';
import 'admin_subscriptions_screen.dart';
import 'admin_tenants_screen.dart';
import 'admin_utility_bills_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _repo = AdminRepository();
  bool _loading = true;
  int _selectedIndex = 0;
  List<Map<String, dynamic>> _landlords = [];
  List<Map<String, dynamic>> _tenants = [];
  List<Map<String, dynamic>> _subs = [];
  List<Map<String, dynamic>> _payments = [];
  List<Map<String, dynamic>> _utilityBills = [];
  Map<String, dynamic> _summary = {};

  static const _screenItems = [
    {'label': 'Overview', 'icon': Icons.dashboard},
    {'label': 'Landlords', 'icon': Icons.house},
    {'label': 'Tenants', 'icon': Icons.people},
    {'label': 'Accounts', 'icon': Icons.manage_accounts},
    {'label': 'Subs', 'icon': Icons.subscriptions},
    {'label': 'Payments', 'icon': Icons.payment},
    {'label': 'Utility', 'icon': Icons.water_drop},
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final landlords = await _repo.getLandlords();
      final tenants = await _repo.getTenants();
      final subs = await _repo.getLandlordSubscriptions();
      final payments = await _repo.getPayments();
      final utilityBills = await _repo.getUtilityBills();
      final summary = await _repo.getAdminSummary();
      if (!mounted) return;
      setState(() {
        _landlords = landlords;
        _tenants = tenants;
        _subs = subs;
        _payments = payments;
        _utilityBills = utilityBills;
        _summary = summary;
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

  void _setSelectedIndex(int index) {
    setState(() => _selectedIndex = index);
  }

  Widget _buildNavigation(double width) {
    if (width < 720) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(
            _screenItems.length,
            (index) {
              final item = _screenItems[index];
              final selected = _selectedIndex == index;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(item['label'] as String),
                  avatar: Icon(
                    item['icon'] as IconData,
                    size: 18,
                    color: selected ? Colors.white : null,
                  ),
                  selected: selected,
                  onSelected: (_) => _setSelectedIndex(index),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const DashboardSkeleton(cardCount: 6);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final showBottomNav = width < 720;

        const mobilePrimaryCount = 4;
        final mobilePrimaryItems = _screenItems.take(mobilePrimaryCount).toList();
        final extraItems = _screenItems.skip(mobilePrimaryCount).toList();

        final destinations = _screenItems
            .map(
              (item) => NavigationDestination(
                icon: Icon(item['icon'] as IconData),
                label: item['label'] as String,
              ),
            )
            .toList();
        final effectiveIndex = _selectedIndex.clamp(0, destinations.length - 1);
        final inMoreSection = _selectedIndex >= mobilePrimaryItems.length;
        final mobileIndex = inMoreSection ? mobilePrimaryItems.length : _selectedIndex;

        Future<void> showMoreSheet() {
          return showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            builder: (sheetContext) {
              return SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ...extraItems.map((item) {
                      final index = _screenItems.indexOf(item);
                      return ListTile(
                        leading: Icon(item['icon'] as IconData),
                        title: Text(item['label'] as String),
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          _setSelectedIndex(index);
                        },
                      );
                    }),
                  ],
                ),
              );
            },
          );
        }

        return Scaffold(
          body: Column(
            children: [
              _buildNavigation(width),
              const Divider(height: 1),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _load,
                  child: IndexedStack(
                    index: effectiveIndex,
                    children: [
                      AdminOverviewScreen(
                        summary: _summary,
                        onSelect: _setSelectedIndex,
                      ),
                      AdminLandlordsScreen(
                        landlords: _landlords,
                        onChanged: _toggleUser,
                      ),
                      AdminTenantsScreen(
                        tenants: _tenants,
                        onChanged: _toggleUser,
                      ),
                      const AdminAccountsScreen(),
                      AdminSubscriptionsScreen(
                        subscriptions: _subs,
                        onStatusChanged: _changeSubStatus,
                      ),
                      AdminPaymentsScreen(payments: _payments),
                      AdminUtilityBillsScreen(utilityBills: _utilityBills),
                    ],
                  ),
                ),
              ),
            ],
          ),            floatingActionButton: _selectedIndex == 3
                ? FloatingActionButton.extended(
                    onPressed: () {
                      // Trigger the FAB inside AdminAccountsScreen via a key or
                      // by navigating — easiest is to let the screen expose its
                      // own FAB, but we expose it here so the shell controls it.
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        showDragHandle: true,
                        builder: (_) => _CreateAccountProxy(onCreated: _load),
                      );
                    },
                    icon: const Icon(Icons.person_add),
                    label: const Text('New Account'),
                  )
                : null,          bottomNavigationBar: showBottomNav && mobilePrimaryItems.isNotEmpty
              ? NavigationBar(
                  selectedIndex: mobileIndex,
                  onDestinationSelected: (index) {
                    if (index == mobilePrimaryItems.length) {
                      showMoreSheet();
                      return;
                    }
                    _setSelectedIndex(index);
                  },
                  labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
                  destinations: [
                    ...mobilePrimaryItems
                        .map(
                          (item) => NavigationDestination(
                            icon: Icon(item['icon'] as IconData),
                            label: item['label'] as String,
                          ),
                        )
                        .toList(),
                    if (extraItems.isNotEmpty)
                      const NavigationDestination(
                        icon: Icon(Icons.more_horiz),
                        label: 'More',
                      ),
                  ],
                )
              : null,
        );
      },
    );
  }
}

/// Thin wrapper so the dashboard FAB can open the create-account sheet
/// without coupling to the internal state of [AdminAccountsScreen].
class _CreateAccountProxy extends StatefulWidget {
  final VoidCallback onCreated;
  const _CreateAccountProxy({required this.onCreated});

  @override
  State<_CreateAccountProxy> createState() => _CreateAccountProxyState();
}

class _CreateAccountProxyState extends State<_CreateAccountProxy> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  String _role = 'landlord';
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await AdminRepository().createAccount(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
        fullName: _nameCtrl.text.trim(),
        role: _role,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onCreated();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Create Account',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Full Name'),
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailCtrl,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Required';
                if (!v.contains('@')) return 'Invalid email';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordCtrl,
              decoration: const InputDecoration(labelText: 'Password'),
              obscureText: true,
              validator: (v) =>
                  (v == null || v.length < 6) ? 'Min 6 characters' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _role,
              decoration: const InputDecoration(labelText: 'Role'),
              items: const [
                DropdownMenuItem(value: 'landlord', child: Text('Landlord')),
                DropdownMenuItem(value: 'tenant', child: Text('Tenant')),
                DropdownMenuItem(value: 'superadmin', child: Text('Superadmin')),
              ],
              onChanged: (v) => setState(() => _role = v ?? 'landlord'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: const TextStyle(color: Colors.red),
                  textAlign: TextAlign.center),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Create Account'),
            ),
          ],
        ),
      ),
    );
  }
}
