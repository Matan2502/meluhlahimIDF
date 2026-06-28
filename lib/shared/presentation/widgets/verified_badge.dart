import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class VerifiedBadge extends StatelessWidget {
  final double size;
  final bool showLabel;
  const VerifiedBadge({super.key, this.size = 16, this.showLabel = false});

  @override
  Widget build(BuildContext context) {
    final icon = Icon(Icons.verified, size: size, color: AppColors.primaryLight);
    if (!showLabel) return icon;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        const SizedBox(width: 4),
        Text('מאומת',
            style: TextStyle(color: AppColors.primaryLight, fontSize: size * 0.8, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class RankBadge extends StatelessWidget {
  final String rank;
  final int points;
  const RankBadge({super.key, required this.rank, required this.points});

  Color get _color {
    switch (rank) {
      case 'אגדה':
        return AppColors.gold;
      case 'מקצוען':
        return AppColors.primaryLight;
      case 'לוחם':
        return AppColors.statusClean;
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.military_tech, size: 14, color: _color),
          const SizedBox(width: 4),
          Text(rank, style: TextStyle(color: _color, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
