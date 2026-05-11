import 'package:flutter/material.dart';
import '../../data/models/subscription_plan_model.dart';
import '../../core/theme/app_colors.dart';

class SubscriptionBadge extends StatelessWidget {
  final LandlordSubscriptionModel? subscription;

  const SubscriptionBadge({super.key, this.subscription});

  @override
  Widget build(BuildContext context) {
    if (subscription == null) return const SizedBox.shrink();

    final plan = subscription!.plan;
    final label = plan?.name ?? 'Free';
    final color = _planColor(label);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        border: Border.all(color: color.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_planIcon(label), color: color, size: 14),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Color _planColor(String planName) {
    final lower = planName.toLowerCase();
    if (lower.contains('enterprise')) return AppColors.planEnterprise;
    if (lower.contains('pro')) return AppColors.planPro;
    return AppColors.planBasic;
  }

  IconData _planIcon(String planName) {
    final lower = planName.toLowerCase();
    if (lower.contains('enterprise')) return Icons.diamond_rounded;
    if (lower.contains('pro')) return Icons.workspace_premium_rounded;
    return Icons.star_outline_rounded;
  }
}
