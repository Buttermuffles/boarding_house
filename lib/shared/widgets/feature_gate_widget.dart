import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';

class FeatureGateWidget extends StatelessWidget {
  final Widget child;
  final bool hasAccess;
  final String featureName;
  final String requiredPlan;

  const FeatureGateWidget({
    super.key,
    required this.child,
    required this.hasAccess,
    required this.featureName,
    this.requiredPlan = 'Pro',
  });

  @override
  Widget build(BuildContext context) {
    if (hasAccess) return child;
    return _UpgradePrompt(
        featureName: featureName, requiredPlan: requiredPlan);
  }
}

class _UpgradePrompt extends StatelessWidget {
  final String featureName;
  final String requiredPlan;

  const _UpgradePrompt(
      {required this.featureName, required this.requiredPlan});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const accent = AppColors.planPro;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lock_rounded, size: 40, color: accent),
            ),
            const SizedBox(height: 24),
            Text(
              featureName,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'This feature is available on the $requiredPlan plan.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              icon: const Icon(Icons.upgrade_rounded),
              label: Text('Upgrade to $requiredPlan'),
              style: FilledButton.styleFrom(backgroundColor: accent),
              onPressed: () => context.push('/plans'),
            ),
          ],
        ),
      ),
    );
  }
}
