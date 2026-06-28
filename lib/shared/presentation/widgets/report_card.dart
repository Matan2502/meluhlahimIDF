import 'package:flutter/material.dart';
import '../../domain/entities/report_entity.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/extensions.dart';
import 'vote_buttons.dart';
import 'verified_badge.dart';

class ReportCard extends StatelessWidget {
  final ReportEntity report;
  final String? zoneName;
  final bool reporterVerified;
  final ValueChanged<int>? onVote;

  const ReportCard({
    super.key,
    required this.report,
    this.zoneName,
    this.reporterVerified = false,
    this.onVote,
  });

  Color get _typeColor {
    switch (report.type) {
      case ReportType.mp:
        return AppColors.statusActive;
      case ReportType.rsr:
        return AppColors.gold;
      case ReportType.clean:
        return AppColors.statusClean;
    }
  }

  IconData get _typeIcon {
    switch (report.type) {
      case ReportType.mp:
        return Icons.local_police;
      case ReportType.rsr:
        return Icons.star;
      case ReportType.clean:
        return Icons.check_circle;
    }
  }

  @override
  Widget build(BuildContext context) {
    final remaining = report.timeRemaining;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _typeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(_typeIcon, color: _typeColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            report.type == ReportType.clean
                                ? 'דווח כנקי'
                                : '${report.typeLabel}${report.mpCount != null ? ' · ${report.mpCount}' : ''}',
                            style: TextStyle(fontWeight: FontWeight.w700, color: _typeColor),
                          ),
                          if (zoneName != null) ...[
                            const SizedBox(width: 6),
                            Text('· $zoneName',
                                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(report.username,
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                          if (reporterVerified) ...[
                            const SizedBox(width: 4),
                            const VerifiedBadge(size: 13),
                          ],
                          const SizedBox(width: 6),
                          Text('· ${report.createdAt.timeAgo}',
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
                if (remaining != null && remaining > Duration.zero)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.timer_outlined, size: 13, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(remaining.short,
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
              ],
            ),
            if (report.description != null && report.description!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(report.description!, style: const TextStyle(fontSize: 14)),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                VoteButtons(
                  upvotes: report.upvotes,
                  downvotes: report.downvotes,
                  userVote: report.userVote,
                  onVote: onVote ?? (_) {},
                ),
                _ConfidenceBar(confidence: report.confidence),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfidenceBar extends StatelessWidget {
  final int confidence;
  const _ConfidenceBar({required this.confidence});

  @override
  Widget build(BuildContext context) {
    final c = confidence.clamp(0, 100);
    final color = c >= 66
        ? AppColors.statusClean
        : c >= 33
            ? AppColors.gold
            : AppColors.statusActive;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('אמינות', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        const SizedBox(width: 6),
        SizedBox(
          width: 48,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: c / 100,
              minHeight: 6,
              backgroundColor: AppColors.surfaceVariant,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
      ],
    );
  }
}
