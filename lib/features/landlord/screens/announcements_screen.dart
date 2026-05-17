import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../data/models/announcement_model.dart';
import '../../../data/repositories/announcement_repository.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/loading_skeleton.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  final _repo = AnnouncementRepository();
  List<AnnouncementModel> _announcements = [];
  bool _loading = true;
  StreamSubscription<List<AnnouncementModel>>? _announcementsSub;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void dispose() {
    _announcementsSub?.cancel();
    super.dispose();
  }

  void _subscribe() {
    _announcementsSub?.cancel();
    final auth = context.read<AuthCubit>().state as AuthAuthenticated;
    _announcementsSub = _repo
        .watchLandlordAnnouncements(landlordId: auth.profile.id)
        .listen((list) {
      if (!mounted) return;
      setState(() {
        _announcements = list;
        _loading = false;
      });
    }, onError: (_) {
      if (mounted) setState(() => _loading = false);
    });
  }

  Future<void> _add() async {
    await showDialog<bool>(
      context: context,
      builder: (_) => const _AnnouncementDialog(),
    );
  }

  Future<void> _edit(AnnouncementModel a) async {
    await showDialog<bool>(
      context: context,
      builder: (_) => _AnnouncementDialog(announcement: a),
    );
  }

  Future<void> _delete(AnnouncementModel a) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Announcement',
      message: 'Delete "${a.title}"?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (confirmed == true) {
      await _repo.deleteAnnouncement(a.id);
    }
  }

  Future<void> _toggleActive(AnnouncementModel a) async {
    await _repo.updateAnnouncement(a.copyWith(isActive: !a.isActive));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Announcements')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.campaign_rounded),
        label: const Text('New Announcement'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _subscribe(),
        child: _loading
            ? const ListPageSkeleton()
            : _announcements.isEmpty
                ? EmptyStateWidget(
                    icon: Icons.campaign_outlined,
                    title: 'No announcements',
                    action: FilledButton.icon(
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('New Announcement'),
                      onPressed: _add,
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                    itemCount: _announcements.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => _AnnouncementCard(
                      announcement: _announcements[i],
                      onEdit: () => _edit(_announcements[i]),
                      onDelete: () => _delete(_announcements[i]),
                      onToggle: () => _toggleActive(_announcements[i]),
                    ),
                  ),
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  final AnnouncementModel announcement;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggle;

  const _AnnouncementCard({
    required this.announcement,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });

  Color _priorityColor() {
    switch (announcement.priority) {
      case 'Emergency':
        return AppColors.error;
      case 'Urgent':
        return AppColors.warning;
      default:
        return AppColors.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _priorityColor();

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: color.withOpacity(0.12),
              child: Icon(Icons.campaign_rounded, color: color),
            ),
            title: Text(announcement.title,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(
                DateFormatter.toLong(announcement.createdAt),
                style: theme.textTheme.bodySmall),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(announcement.priority,
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: color)),
                ),
                PopupMenuButton(
                  itemBuilder: (_) => [
                    PopupMenuItem(
                        value: 'toggle',
                        child: Text(announcement.isActive
                            ? 'Deactivate'
                            : 'Activate')),
                    const PopupMenuItem(
                        value: 'edit', child: Text('Edit')),
                    const PopupMenuItem(
                        value: 'delete', child: Text('Delete')),
                  ],
                  onSelected: (v) {
                    if (v == 'edit') {
                      onEdit();
                    } else if (v == 'delete') {
                      onDelete();
                    } else {
                      onToggle();
                    }
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text(announcement.body,
                style: theme.textTheme.bodyMedium),
          ),
          if (!announcement.isActive)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('Inactive',
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: Colors.grey)),
              ),
            ),
        ],
      ),
    );
  }
}

class _AnnouncementDialog extends StatefulWidget {
  final AnnouncementModel? announcement;
  const _AnnouncementDialog({this.announcement});

  @override
  State<_AnnouncementDialog> createState() => _AnnouncementDialogState();
}

class _AnnouncementDialogState extends State<_AnnouncementDialog> {
  final _formKey = GlobalKey<FormState>();
  final _repo = AnnouncementRepository();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;
  String _priority = 'Normal';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(
        text: widget.announcement?.title ?? '');
    _bodyCtrl =
        TextEditingController(text: widget.announcement?.body ?? '');
    _priority = widget.announcement?.priority ?? 'Normal';
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final auth = context.read<AuthCubit>().state as AuthAuthenticated;
      final a = AnnouncementModel(
        id: widget.announcement?.id ?? const Uuid().v4(),
        landlordId: auth.profile.id,
        title: _titleCtrl.text.trim(),
        body: _bodyCtrl.text.trim(),
        priority: _priority,
        isActive: widget.announcement?.isActive ?? true,
        createdAt: widget.announcement?.createdAt ?? DateTime.now(),
      );
      if (widget.announcement == null) {
        await _repo.createAnnouncement(a);
      } else {
        await _repo.updateAnnouncement(a);
      }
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
      title: Text(widget.announcement == null
          ? 'New Announcement'
          : 'Edit Announcement'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Title *'),
                validator: (v) =>
                    v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bodyCtrl,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Message *'),
                validator: (v) =>
                    v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _priority,
                decoration: const InputDecoration(labelText: 'Priority'),
                items: ['Normal', 'Urgent', 'Emergency']
                    .map((p) =>
                        DropdownMenuItem(value: p, child: Text(p)))
                    .toList(),
                onChanged: (v) => setState(() => _priority = v!),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
