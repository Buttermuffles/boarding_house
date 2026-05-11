import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

enum StatusType { paid, pending, overdue, occupied, available, maintenance }

class StatusBadge extends StatelessWidget {
  final String label;
  final StatusType? type;
  final Color? color;

  const StatusBadge({
    super.key,
    required this.label,
    this.type,
    this.color,
  });

  factory StatusBadge.fromPaymentStatus(String status) {
    final type = switch (status.toLowerCase()) {
      'paid' => StatusType.paid,
      'overdue' => StatusType.overdue,
      _ => StatusType.pending,
    };
    return StatusBadge(label: status, type: type);
  }

  factory StatusBadge.fromRoomStatus(String status) {
    final type = switch (status.toLowerCase()) {
      'occupied' => StatusType.occupied,
      'available' => StatusType.available,
      _ => StatusType.maintenance,
    };
    return StatusBadge(label: status, type: type);
  }

  Color _bg() {
    if (color != null) return color!.withOpacity(0.12);
    return switch (type) {
      StatusType.paid => AppColors.success.withOpacity(0.12),
      StatusType.overdue => AppColors.error.withOpacity(0.12),
      StatusType.pending => AppColors.warning.withOpacity(0.12),
      StatusType.occupied => AppColors.info.withOpacity(0.12),
      StatusType.available => AppColors.success.withOpacity(0.12),
      StatusType.maintenance => AppColors.warning.withOpacity(0.12),
      null => Colors.grey.withOpacity(0.12),
    };
  }

  Color _fg() {
    if (color != null) return color!;
    return switch (type) {
      StatusType.paid => AppColors.success,
      StatusType.overdue => AppColors.error,
      StatusType.pending => AppColors.warning,
      StatusType.occupied => AppColors.info,
      StatusType.available => AppColors.success,
      StatusType.maintenance => AppColors.warning,
      null => Colors.grey,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _bg(),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: _fg(),
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }
}
