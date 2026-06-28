import 'package:flutter/material.dart';
import '../../domain/entities/location_entity.dart';
import '../../../core/theme/app_theme.dart';

class StatusDot extends StatelessWidget {
  final LocationStatus status;
  final double size;
  final bool pulse;
  const StatusDot({super.key, required this.status, this.size = 12, this.pulse = true});

  Color get _color {
    switch (status) {
      case LocationStatus.clean:
        return AppColors.statusClean;
      case LocationStatus.active:
        return AppColors.statusActive;
      case LocationStatus.unknown:
        return AppColors.statusUnknown;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _color,
        shape: BoxShape.circle,
        boxShadow: status == LocationStatus.active && pulse
            ? [BoxShadow(color: _color.withValues(alpha: 0.6), blurRadius: 8, spreadRadius: 2)]
            : null,
      ),
    );
  }
}

extension LocationStatusLabel on LocationStatus {
  String get label {
    switch (this) {
      case LocationStatus.clean:
        return 'נקי';
      case LocationStatus.active:
        return 'מ"צ פעיל';
      case LocationStatus.unknown:
        return 'לא ידוע';
    }
  }

  Color get color {
    switch (this) {
      case LocationStatus.clean:
        return AppColors.statusClean;
      case LocationStatus.active:
        return AppColors.statusActive;
      case LocationStatus.unknown:
        return AppColors.statusUnknown;
    }
  }
}
