import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../data/models/maintenance_request_model.dart';
import '../../../data/repositories/request_repository.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/loading_skeleton.dart';

class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  final _repo = RequestRepository();
  List<MaintenanceRequestModel> _requests = [];
  bool _loading = true;
  String? _statusFilter;
  StreamSubscription<List<MaintenanceRequestModel>>? _requestsSub;

  @override
  void initState() {
    super.initState();
    _initSubscription();
  }

  Future<void> _initSubscription() async {
    setState(() => _loading = true);
    try {
      final auth = context.read<AuthCubit>().state as AuthAuthenticated;
      _requestsSub?.cancel();
      _requestsSub = _repo
          .watchRequests(
        landlordId: auth.profile.id,
        statusFilter: _statusFilter,
      )
          .listen((list) {
        if (!mounted) return;
        setState(() {
          _requests = list;
          _loading = false;
        });
      }, onError: (_) {
        if (mounted) setState(() => _loading = false);
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _requestsSub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final auth = context.read<AuthCubit>().state as AuthAuthenticated;
      final list = await _repo.getRequests(
          landlordId: auth.profile.id, statusFilter: _statusFilter);
      if (mounted) setState(() => _requests = list);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resolve(MaintenanceRequestModel req) async {
    final remarksCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Resolve Request'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(req.title),
            const SizedBox(height: 12),
            TextField(
              controller: remarksCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                  labelText: 'Remarks (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Resolve')),
        ],
      ),
    );
    if (confirmed == true) {
      await _repo.resolveRequest(
        requestId: req.id,
        remarks: remarksCtrl.text.trim(),
      );
      _load();
    }
    remarksCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Maintenance Requests'),
        actions: [
          PopupMenuButton<String?>(
            icon: const Icon(Icons.filter_list_rounded),
            onSelected: (v) {
              setState(() => _statusFilter = v);
              _initSubscription();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: null, child: Text('All')),
              const PopupMenuItem(
                  value: 'Pending', child: Text('Pending')),
              const PopupMenuItem(
                  value: 'In Progress', child: Text('In Progress')),
              const PopupMenuItem(
                  value: 'Resolved', child: Text('Resolved')),
              const PopupMenuItem(
                  value: 'Cancelled', child: Text('Cancelled')),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const ListPageSkeleton()
            : _requests.isEmpty
                ? const EmptyStateWidget(
                    icon: Icons.build_outlined,
                    title: 'No maintenance requests',
                  )
                : Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _requests.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) => _RequestCard(
                            request: _requests[i],
                            onResolve: () => _resolve(_requests[i]),
                          ),
                        ),
                    ),
                  ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final MaintenanceRequestModel request;
  final VoidCallback onResolve;

  const _RequestCard({required this.request, required this.onResolve});

  Color _urgencyColor() {
    switch (request.urgency) {
      case 'Emergency':
        return AppColors.error;
      case 'High':
        return AppColors.warning;
      case 'Normal':
        return AppColors.info;
      default:
        return Colors.grey;
    }
  }

  Color _statusColor() {
    switch (request.status) {
      case 'Resolved':
        return AppColors.success;
      case 'In Progress':
        return AppColors.info;
      case 'Cancelled':
        return Colors.grey;
      default:
        return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final urgencyColor = _urgencyColor();
    final statusColor = _statusColor();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(request.title,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(request.status,
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: statusColor)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                    '${request.tenantName ?? request.tenantId} · Room ${request.roomNumber ?? '?'}',
                    style: theme.textTheme.bodySmall),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: urgencyColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(request.urgency,
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: urgencyColor)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(request.description,
                style: theme.textTheme.bodyMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                    DateFormatter.relativeTime(request.createdAt),
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant)),
                const Spacer(),
                if (request.isPending)
                  TextButton.icon(
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: const Text('Resolve'),
                    onPressed: onResolve,
                  ),
              ],
            ),
            if (request.remarks != null) ...[
              const Divider(height: 16),
              Text('Remarks: ${request.remarks!}',
                  style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic)),
            ],
          ],
        ),
      ),
    );
  }
}
