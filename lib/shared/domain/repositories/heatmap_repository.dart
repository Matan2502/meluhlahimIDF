import 'package:fpdart/fpdart.dart';
import '../entities/heatmap_entity.dart';
import '../../../core/error/failures.dart';

abstract class HeatmapRepository {
  Future<Either<Failure, HeatmapEntity>> getHeatmap(String locationId);
}
