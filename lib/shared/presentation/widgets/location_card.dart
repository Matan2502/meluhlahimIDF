import 'package:flutter/material.dart';
import '../../domain/entities/location_entity.dart';
import '../../../core/theme/app_theme.dart';
import 'status_dot.dart';

class LocationCard extends StatelessWidget {
  final LocationEntity location;
  final bool isSubscribed;
  final VoidCallback onTap;
  final VoidCallback? onToggleSubscribe;

  const LocationCard({
    super.key,
    required this.location,
    required this.onTap,
    this.isSubscribed = false,
    this.onToggleSubscribe,
  });

  IconData get _typeIcon {
    switch (location.type) {
      case LocationType.base:
        return Icons.shield;
      case LocationType.trainStation:
        return Icons.train;
      case LocationType.busStation:
        return Icons.directions_bus;
      case LocationType.other:
        return Icons.place;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: location.status.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_typeIcon, color: location.status.color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StatusDot(status: location.status, size: 10),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(location.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('${location.typeLabel} · ${location.city}',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    const SizedBox(height: 2),
                    Text(
                      location.status.label,
                      style: TextStyle(
                        color: location.status.color,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (onToggleSubscribe != null)
                IconButton(
                  onPressed: onToggleSubscribe,
                  icon: Icon(
                    isSubscribed ? Icons.notifications_active : Icons.notifications_none,
                    color: isSubscribed ? AppColors.primary : AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
