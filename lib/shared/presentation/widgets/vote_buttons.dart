import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

/// Up/down vote control. [userVote] is +1, -1 or null. Calls back with the
/// chosen vote; disabled visually once the user has voted.
class VoteButtons extends StatelessWidget {
  final int upvotes;
  final int downvotes;
  final int? userVote;
  final ValueChanged<int> onVote;

  const VoteButtons({
    super.key,
    required this.upvotes,
    required this.downvotes,
    required this.onVote,
    this.userVote,
  });

  @override
  Widget build(BuildContext context) {
    final voted = userVote != null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _VoteChip(
          icon: Icons.thumb_up,
          count: upvotes,
          active: userVote == 1,
          activeColor: AppColors.statusClean,
          onTap: voted ? null : () => onVote(1),
        ),
        const SizedBox(width: 8),
        _VoteChip(
          icon: Icons.thumb_down,
          count: downvotes,
          active: userVote == -1,
          activeColor: AppColors.statusActive,
          onTap: voted ? null : () => onVote(-1),
        ),
      ],
    );
  }
}

class _VoteChip extends StatelessWidget {
  final IconData icon;
  final int count;
  final bool active;
  final Color activeColor;
  final VoidCallback? onTap;

  const _VoteChip({
    required this.icon,
    required this.count,
    required this.active,
    required this.activeColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? activeColor : AppColors.textSecondary;
    return Material(
      color: active ? activeColor.withValues(alpha: 0.15) : AppColors.surfaceVariant,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text('$count', style: TextStyle(color: color, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
