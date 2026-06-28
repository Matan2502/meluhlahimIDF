import 'package:equatable/equatable.dart';

class HeatmapSlot extends Equatable {
  final int weekday; // 0=Sunday, 6=Saturday
  final int hour;    // 0-23
  final double avgReportsCount;
  final int sampleSize;

  const HeatmapSlot({
    required this.weekday,
    required this.hour,
    required this.avgReportsCount,
    required this.sampleSize,
  });

  String get weekdayLabel {
    const labels = ['א׳', 'ב׳', 'ג׳', 'ד׳', 'ה׳', 'ו׳', 'ש׳'];
    return labels[weekday];
  }

  @override
  List<Object> get props => [weekday, hour, avgReportsCount, sampleSize];
}

class HeatmapEntity extends Equatable {
  final String locationId;
  final List<HeatmapSlot> slots;

  const HeatmapEntity({required this.locationId, required this.slots});

  double get maxValue => slots.isEmpty ? 1 : slots.map((s) => s.avgReportsCount).reduce((a, b) => a > b ? a : b);

  double normalizedValue(HeatmapSlot slot) {
    final max = maxValue;
    return max == 0 ? 0 : slot.avgReportsCount / max;
  }

  @override
  List<Object> get props => [locationId, slots];
}
