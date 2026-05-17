import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../data/models/maintenance_request_model.dart';
import '../../../data/repositories/request_repository.dart';
import '../../../data/repositories/tenant_repository.dart';
import '../../../data/services/storage_service.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/loading_skeleton.dart';

class TenantRequestsScreen extends StatefulWidget {
  const TenantRequestsScreen({super.key});

  @override
  State<TenantRequestsScreen> createState() =>
      _TenantRequestsScreenState();
}

class _TenantRequestsScreenState extends State<TenantRequestsScreen> {
  final _repo = RequestRepository();
  final _tenantRepo = TenantRepository();
  List<MaintenanceRequestModel> _requests = [];
  bool _loading = true;
  String? _tenantId;
  String? _landlordId;
  String? _roomId;
  StreamSubscription<List<MaintenanceRequestModel>>? _requestsSub;

  @override
  void initState() {
    super.initState();
    _initTenantSubscription();
  }

  Future<void> _initTenantSubscription() async {
    setState(() => _loading = true);
    try {
      final auth = context.read<AuthCubit>().state as AuthAuthenticated;
      final tenant = await _tenantRepo.getTenantByUserId(auth.profile.id);
      if (tenant == null) return;

      _tenantId = tenant.id;
      _landlordId = tenant.landlordId;
      _roomId = tenant.roomId;

      _requestsSub?.cancel();
      _requestsSub = _repo
          .watchRequests(tenantId: tenant.id)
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
    if (_tenantId == null) return _initTenantSubscription();
    setState(() => _loading = true);
    try {
      final list = await _repo.getRequests(tenantId: _tenantId);
      if (mounted) setState(() => _requests = list);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _newRequest() async {
    if (_tenantId == null || _landlordId == null) return;
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => _NewRequestDialog(
          tenantId: _tenantId!,
          landlordId: _landlordId!,
          roomId: _roomId),
    );
    if (result == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Maintenance Requests'),
        automaticallyImplyLeading: false,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _newRequest,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Request'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const ListPageSkeleton()
            : _requests.isEmpty
                ? EmptyStateWidget(
                    icon: Icons.build_outlined,
                    title: 'No requests yet',
                    action: FilledButton.icon(
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('New Request'),
                      onPressed: _newRequest,
                    ),
                  )
                : ListView.separated(
                    padding:
                        const EdgeInsets.fromLTRB(16, 8, 16, 80),
                    itemCount: _requests.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 8),
                    itemBuilder: (_, i) =>
                        _RequestTile(request: _requests[i]),
                  ),
      ),
    );
  }
}

class _RequestTile extends StatelessWidget {
  final MaintenanceRequestModel request;
  const _RequestTile({required this.request});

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
    final color = _statusColor();
    return Card(
      child: ListTile(
        leading: const Icon(Icons.build_rounded),
        title: Text(request.title,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
            '${request.category} · ${DateFormatter.relativeTime(request.createdAt)}'),
        trailing: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(request.status,
              style: theme.textTheme.labelSmall?.copyWith(color: color)),
        ),
      ),
    );
  }
}

class _NewRequestDialog extends StatefulWidget {
  final String tenantId;
  final String landlordId;
  final String? roomId;

  const _NewRequestDialog({
    required this.tenantId,
    required this.landlordId,
    this.roomId,
  });

  @override
  State<_NewRequestDialog> createState() => _NewRequestDialogState();
}

class _NewRequestDialogState extends State<_NewRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _repo = RequestRepository();
  final _storageService = StorageService();
  final _picker = ImagePicker();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _category = 'Plumbing';
  String _urgency = 'Normal';
  bool _saving = false;
  List<String> _photoUrls = [];

  static const _categories = [
    'Plumbing',
    'Electrical',
    'HVAC',
    'Appliance',
    'Structural',
    'Pest Control',
    'Other'
  ];
  static const _urgencies = ['Low', 'Normal', 'High', 'Emergency'];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final file =
        await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (file == null) return;
    final url = await _storageService.uploadRequestPhoto(
      widget.tenantId,
      File(file.path),
      _photoUrls.length,
    );
    if (mounted) setState(() => _photoUrls.add(url));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final req = MaintenanceRequestModel(
        id: const Uuid().v4(),
        tenantId: widget.tenantId,
        landlordId: widget.landlordId,
        roomId: widget.roomId,
        category: _category,
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        urgency: _urgency,
        status: 'Pending',
        photoUrls: _photoUrls,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await _repo.createRequest(req);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Maintenance Request'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: _category,
                  decoration:
                      const InputDecoration(labelText: 'Category'),
                  items: _categories
                      .map((c) =>
                          DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setState(() => _category = v!),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title *'),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 4,
                  decoration:
                      const InputDecoration(labelText: 'Description *'),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _urgency,
                  decoration: const InputDecoration(labelText: 'Urgency'),
                  items: _urgencies
                      .map((u) =>
                          DropdownMenuItem(value: u, child: Text(u)))
                      .toList(),
                  onChanged: (v) => setState(() => _urgency = v!),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label:
                      Text('Add Photo (${_photoUrls.length} added)'),
                  onPressed: _pickPhoto,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Submit'),
        ),
      ],
    );
  }
}
