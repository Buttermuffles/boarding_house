import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../data/models/room_model.dart';
import '../../../data/repositories/room_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import 'room_form_screen.dart';

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key});

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  final _repo = RoomRepository();
  final _scrollController = ScrollController();
  List<RoomModel> _rooms = [];
  bool _loading = true;
  String? _error;
  String? _statusFilter;
  bool _gridView = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final auth = context.read<AuthCubit>().state as AuthAuthenticated;
      final rooms = await _repo.getRooms(
        landlordId: auth.profile.id,
        statusFilter: _statusFilter,
      );
      if (mounted) setState(() => _rooms = rooms);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addRoom() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const RoomFormScreen()),
    );
    if (result == true) _load();
  }

  Future<void> _editRoom(RoomModel room) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => RoomFormScreen(room: room)),
    );
    if (result == true) _load();
  }

  Future<void> _deleteRoom(RoomModel room) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Room',
      message: 'Delete room ${room.roomNumber}? This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (confirmed == true) {
      await _repo.deleteRoom(room.id);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rooms'),
        actions: [
          IconButton(
            icon: Icon(_gridView ? Icons.list_rounded : Icons.grid_view_rounded),
            onPressed: () => setState(() => _gridView = !_gridView),
          ),
          PopupMenuButton<String?>(
            icon: const Icon(Icons.filter_list_rounded),
            onSelected: (v) {
              setState(() => _statusFilter = v);
              _load();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: null, child: Text('All')),
              const PopupMenuItem(
                  value: 'Available', child: Text('Available')),
              const PopupMenuItem(
                  value: 'Occupied', child: Text('Occupied')),
              const PopupMenuItem(
                  value: 'Maintenance', child: Text('Maintenance')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addRoom,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Room'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
          ? (_gridView
            ? const GridPageSkeleton()
            : const ListPageSkeleton())
            : _error != null
                ? Center(child: Text(_error!))
                : _rooms.isEmpty
                    ? EmptyStateWidget(
                        icon: Icons.meeting_room_outlined,
                        title: 'No rooms yet',
                        subtitle: 'Add your first room to get started.',
                        action: FilledButton.icon(
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add Room'),
                          onPressed: _addRoom,
                        ),
                      )
                    : _gridView
                        ? _buildGrid()
                        : _buildList(),
      ),
    );
  }

  Widget _buildGrid() => LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final crossAxisCount = width < 520
              ? 1
              : width < 840
                  ? 2
                  : 3;
          final childAspectRatio = width < 520 ? 1.4 : 1.1;

          return GridView.builder(
            key: const PageStorageKey('roomsGrid'),
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: childAspectRatio,
            ),
            itemCount: _rooms.length,
            itemBuilder: (_, i) => _RoomGridCard(
              room: _rooms[i],
              onEdit: () => _editRoom(_rooms[i]),
              onDelete: () => _deleteRoom(_rooms[i]),
            ),
          );
        },
      );

  Widget _buildList() => ListView.separated(
        key: const PageStorageKey('roomsList'),
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount: _rooms.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) => _RoomListTile(
          room: _rooms[i],
          onEdit: () => _editRoom(_rooms[i]),
          onDelete: () => _deleteRoom(_rooms[i]),
        ),
      );
}

class _RoomGridCard extends StatelessWidget {
  final RoomModel room;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RoomGridCard(
      {required this.room, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Room ${room.roomNumber}',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  PopupMenuButton(
                    icon: const Icon(Icons.more_vert, size: 18),
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                          value: 'edit', child: Text('Edit')),
                      const PopupMenuItem(
                          value: 'delete', child: Text('Delete')),
                    ],
                    onSelected: (v) =>
                        v == 'edit' ? onEdit() : onDelete(),
                  ),
                ],
              ),
              Text('Floor ${room.floor} · ${room.roomType}',
                  style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant)),
              const Spacer(),
              StatusBadge.fromRoomStatus(room.status),
              const SizedBox(height: 8),
              Text(
                CurrencyFormatter.format(room.monthlyRate),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              Text('/ month',
                  style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoomListTile extends StatelessWidget {
  final RoomModel room;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RoomListTile(
      {required this.room, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withOpacity(0.12),
          child: Text(
            room.roomNumber,
            style: const TextStyle(
                color: AppColors.primary, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text('Room ${room.roomNumber}',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('Floor ${room.floor} · ${room.roomType}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(CurrencyFormatter.format(room.monthlyRate),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary)),
                StatusBadge.fromRoomStatus(room.status),
              ],
            ),
            PopupMenuButton(
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                const PopupMenuItem(
                    value: 'delete', child: Text('Delete')),
              ],
              onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
            ),
          ],
        ),
      ),
    );
  }
}
