import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fpdart/fpdart.dart';
import '../../domain/entities/heatmap_entity.dart';
import '../../domain/repositories/heatmap_repository.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/app_constants.dart';

class HeatmapRepositoryImpl implements HeatmapRepository {
  final FirebaseFirestore _db;
  HeatmapRepositoryImpl(this._db);

  @override
  Future<Either<Failure, HeatmapEntity>> getHeatmap(String locationId) async {
    try {
      final snap = await _db
          .collection(AppConstants.colHeatmap)
          .doc(locationId)
          .collection(AppConstants.colHourly)
          .get();

      final slots = <HeatmapSlot>[];
      for (final doc in snap.docs) {
        // doc id format: "{weekday}_{hour}" e.g. "0_08"
        final parts = doc.id.split('_');
        if (parts.length != 2) continue;
        final weekday = int.tryParse(parts[0]);
        final hour = int.tryParse(parts[1]);
        if (weekday == null || hour == null) continue;
        final data = doc.data();
        slots.add(HeatmapSlot(
          weekday: weekday,
          hour: hour,
          avgReportsCount: (data['avgReportsCount'] ?? 0).toDouble(),
          sampleSize: data['sampleSize'] ?? 0,
        ));
      }
      return right(HeatmapEntity(locationId: locationId, slots: slots));
    } catch (e) {
      return left(ServerFailure('$e'));
    }
  }
}
