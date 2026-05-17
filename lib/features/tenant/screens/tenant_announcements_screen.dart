import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../data/models/announcement_model.dart';
import '../../../data/repositories/announcement_repository.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/loading_skeleton.dart';

class TenantAnnouncementsScreen extends StatefulWidget {
  const TenantAnnouncementsScreen({super.key});

  @override
  State<TenantAnnouncementsScreen> createState() =>
      _TenantAnnouncementsScreenState();
}

class _TenantAnnouncementsScreenState
    extends State<TenantAnnouncementsScreen> {
  final _repo = AnnouncementRepository();
  List<AnnouncementModel> _announcements = [];
  bool _loading = true;
  StreamSubscription<List<AnnouncementModel>>? _announcementsSub;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
    _announcementsSub?.cancel();
    final auth = context.read<AuthCubit>().state as AuthAuthenticated;
    _announcementsSub = _repo
        .watchTenantAnnouncements(userId: auth.profile.id)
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

  @override
  void dispose() {
    _announcementsSub?.cancel();
    super.dispose();
  }

  Future<void> _markRead(AnnouncementModel a) async {
    if (a.isRead) return;
    final auth = context.read<AuthCubit>().state as AuthAuthenticated;
    await _repo.markAsRead(a.id, auth.profile.id);
    if (mounted) {
      setState(() {
        final i = _announcements.indexOf(a);
        if (i >= 0) _announcements[i] = a.copyWith(isRead: true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Announcements'),
        automaticallyImplyLeading: false,
      ),
      body: RefreshIndicator(
        onRefresh: () async => _subscribe(),
        child: _loading
            ? const ListPageSkeleton()
            : _announcements.isEmpty
                ? const EmptyStateWidget(
                    icon: Icons.campaign_outlined,
                    title: 'No announcements',
                    subtitle: 'Your landlord has not posted anything yet.',
                  )
                : Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _announcements.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) => _AnnouncementCard(
                            announcement: _announcements[i],
                            onTap: () => _markRead(_announcements[i]),
                          ),
                        ),
                    ),
                  ),
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  final AnnouncementModel announcement;
  final VoidCallback onTap;

  const _AnnouncementCard(
      {required this.announcement, required this.onTap});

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
    final isUnread = !announcement.isRead;

    return Card(
      elevation: isUnread ? 2 : 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isUnread ? AppColors.primary : Colors.transparent,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      announcement.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: isUnread
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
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
                ],
              ),
              const SizedBox(height: 8),
              Text(announcement.body,
                  style: theme.textTheme.bodyMedium),
              const SizedBox(height: 8),
              Text(DateFormatter.relativeTime(announcement.createdAt),
                  style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}
