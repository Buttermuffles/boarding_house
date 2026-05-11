import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme/app_colors.dart';

class TenantAvatar extends StatelessWidget {
  final String? avatarUrl;
  final String name;
  final double radius;

  const TenantAvatar({
    super.key,
    this.avatarUrl,
    required this.name,
    this.radius = 20,
  });

  String get _initials {
    final parts = name.trim().split(' ');
    return parts.map((p) => p.isNotEmpty ? p[0] : '').take(2).join();
  }

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary.withOpacity(0.12),
      child: avatarUrl != null
          ? ClipOval(
              child: CachedNetworkImage(
                imageUrl: avatarUrl!,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                placeholder: (_, __) => _initialsWidget,
                errorWidget: (_, __, ___) => _initialsWidget,
              ),
            )
          : _initialsWidget,
    );
  }

  Widget get _initialsWidget => Text(
        _initials,
        style: TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.7,
        ),
      );
}
