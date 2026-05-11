import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../data/models/room_model.dart';
import '../widgets/status_badge.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/theme/app_colors.dart';

class RoomCard extends StatelessWidget {
  final RoomModel room;
  final VoidCallback? onTap;
  final List<Widget>? actions;

  const RoomCard({
    super.key,
    required this.room,
    this.onTap,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasPhoto = room.photoUrls.isNotEmpty;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasPhoto)
              AspectRatio(
                aspectRatio: 16 / 9,
                child: CachedNetworkImage(
                  imageUrl: room.photoUrls.first,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    color: theme.colorScheme.surfaceVariant,
                    child: const Center(
                        child: Icon(Icons.image_outlined, size: 40)),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: theme.colorScheme.surfaceVariant,
                    child: const Center(
                        child: Icon(Icons.broken_image_outlined, size: 40)),
                  ),
                ),
              )
            else
              Container(
                height: 100,
                color: AppColors.primary.withOpacity(0.08),
                child: const Center(
                    child: Icon(Icons.meeting_room_outlined,
                        size: 48, color: AppColors.primary)),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('Room ${room.roomNumber}',
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.bold)),
                      ),
                      StatusBadge.fromRoomStatus(room.status),
                    ],
                  ),
                  Text('Floor ${room.floor} · ${room.roomType}',
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 4),
                  Text(CurrencyFormatter.format(room.monthlyRate),
                      style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary)),
                  Text('/month', style: theme.textTheme.bodySmall),
                  if (actions != null) ...[
                    const SizedBox(height: 8),
                    Row(children: actions!),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
