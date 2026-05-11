import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../data/models/tenant_model.dart';
import '../../../data/repositories/tenant_repository.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import 'tenant_form_screen.dart';

class TenantsScreen extends StatefulWidget {
  const TenantsScreen({super.key});

  @override
  State<TenantsScreen> createState() => _TenantsScreenState();
}

class _TenantsScreenState extends State<TenantsScreen> {
  final _repo = TenantRepository();
  List<TenantModel> _tenants = [];
  bool _loading = true;
  String? _error;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final auth = context.read<AuthCubit>().state as AuthAuthenticated;
      final tenants = await _repo.getTenants(
        landlordId: auth.profile.id,
        search: _search.isEmpty ? null : _search,
      );
      if (mounted) setState(() => _tenants = tenants);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addTenant() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const TenantFormScreen()),
    );
    if (result == true) _load();
  }

  Future<void> _editTenant(TenantModel tenant) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TenantFormScreen(tenant: tenant)),
    );
    if (result == true) _load();
  }

  Future<void> _deactivateTenant(TenantModel tenant) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Move Out Tenant',
      message:
          'Move out ${tenant.displayName}? Their room will be set to Available.',
      confirmLabel: 'Move Out',
      destructive: true,
    );
    if (confirmed == true) {
      await _repo.deactivateTenant(tenant.id);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tenants'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search tenants...',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
              onChanged: (v) {
                _search = v;
                _load();
              },
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addTenant,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Add Tenant'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const ListPageSkeleton(showSearchBar: true)
            : _error != null
                ? Center(child: Text(_error!))
                : _tenants.isEmpty
                    ? EmptyStateWidget(
                        icon: Icons.people_outlined,
                        title: 'No tenants yet',
                        subtitle: 'Add your first tenant to get started.',
                        action: FilledButton.icon(
                          icon: const Icon(Icons.person_add_rounded),
                          label: const Text('Add Tenant'),
                          onPressed: _addTenant,
                        ),
                      )
                    : Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 900),
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                            itemCount: _tenants.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, i) => _TenantCard(
                              tenant: _tenants[i],
                              onEdit: () => _editTenant(_tenants[i]),
                              onMoveOut: () =>
                                  _deactivateTenant(_tenants[i]),
                            ),
                          ),
                        ),
                      ),
      ),
    );
  }
}

class _TenantCard extends StatelessWidget {
  final TenantModel tenant;
  final VoidCallback onEdit;
  final VoidCallback onMoveOut;

  const _TenantCard(
      {required this.tenant,
      required this.onEdit,
      required this.onMoveOut});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = tenant.displayName;
    final initials = name.isNotEmpty
        ? name.trim().split(' ').map((p) => p[0]).take(2).join()
        : '?';

    return Card(
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: AppColors.primary.withOpacity(0.12),
          backgroundImage: tenant.profile?.avatarUrl != null
              ? NetworkImage(tenant.profile!.avatarUrl!)
              : null,
          child: tenant.profile?.avatarUrl == null
              ? Text(
                  initials,
                  style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold),
                )
              : null,
        ),
        title: Text(name,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tenant.roomDisplay,
                style: theme.textTheme.bodySmall),
            Text(
                'Moved in: ${DateFormatter.toLong(tenant.moveInDate)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                )),
          ],
        ),
        trailing: PopupMenuButton(
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Text('Edit')),
            const PopupMenuItem(
                value: 'moveout',
                child:
                    Text('Move Out', style: TextStyle(color: Colors.red))),
          ],
          onSelected: (v) => v == 'edit' ? onEdit() : onMoveOut(),
        ),
      ),
    );
  }
}
