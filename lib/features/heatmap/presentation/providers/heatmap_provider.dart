import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/providers.dart';
import '../../../../shared/domain/entities/heatmap_entity.dart';

final heatmapProvider = FutureProvider.family<HeatmapEntity?, String>((ref, locationId) async {
  final result = await ref.watch(heatmapRepositoryProvider).getHeatmap(locationId);
  return result.fold((_) => null, (h) => h);
});
