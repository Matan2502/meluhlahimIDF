import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/domain/entities/location_entity.dart';

/// Pre-rendered marker bitmaps keyed by "{type}_{status}", plus a "my location"
/// dot. Active locations are drawn larger with a red glow so they pop.
class MarkerIcons {
  final Map<String, BitmapDescriptor> _byKey;
  final BitmapDescriptor myLocation;
  final Map<int, BitmapDescriptor> _clusters;
  const MarkerIcons(this._byKey, this.myLocation, this._clusters);

  BitmapDescriptor forLocation(LocationType type, LocationStatus status) =>
      _byKey['${type.name}_${status.name}'] ??
      _byKey['other_unknown'] ??
      BitmapDescriptor.defaultMarker;

  /// Cluster bubble for [count] grouped markers (clamped to the built range).
  BitmapDescriptor clusterIcon(int count) {
    final c = count.clamp(2, _maxCluster);
    return _clusters[c] ?? _clusters[_maxCluster] ?? BitmapDescriptor.defaultMarker;
  }
}

const int _maxCluster = 60; // counts >= 60 render as "60+"

IconData iconForType(LocationType type) {
  switch (type) {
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

Color colorForStatus(LocationStatus status) {
  switch (status) {
    case LocationStatus.active:
      return AppColors.statusActive;
    case LocationStatus.clean:
      return AppColors.statusClean;
    case LocationStatus.unknown:
      return AppColors.statusUnknown;
  }
}

/// Builds and caches all 12 (type × status) marker bitmaps once.
Future<MarkerIcons> buildMarkerIcons() async {
  final map = <String, BitmapDescriptor>{};
  for (final type in LocationType.values) {
    for (final status in LocationStatus.values) {
      map['${type.name}_${status.name}'] = await _paintPin(
        icon: iconForType(type),
        color: colorForStatus(status),
        prominent: status == LocationStatus.active,
      );
    }
  }
  final myLoc = await _paintDot(const Color(0xFF2196F3));
  final clusters = <int, BitmapDescriptor>{};
  for (var n = 2; n <= _maxCluster; n++) {
    clusters[n] = await _paintCluster(n);
  }
  return MarkerIcons(map, myLoc, clusters);
}

/// A round "count" bubble for a cluster of markers (Google-Maps style).
Future<BitmapDescriptor> _paintCluster(int count) async {
  const double size = 132;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final center = const Offset(size / 2, size / 2);
  final radius = size / 2 - 8;
  // soft glow + shadow
  canvas.drawCircle(
    center,
    radius + 6,
    Paint()
      ..color = AppColors.primary.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
  );
  canvas.drawCircle(center, radius, Paint()..color = AppColors.primary);
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7,
  );
  final label = count >= _maxCluster ? '$_maxCluster+' : '$count';
  final tp = TextPainter(textDirection: TextDirection.ltr)
    ..text = TextSpan(
      text: label,
      style: TextStyle(
        fontSize: label.length >= 3 ? size * 0.30 : size * 0.40,
        fontWeight: FontWeight.w800,
        color: Colors.white,
        height: 1.0,
      ),
    )
    ..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  final image = await recorder.endRecording().toImage(size.ceil(), size.ceil());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return BitmapDescriptor.bytes(data!.buffer.asUint8List(), imagePixelRatio: 3.0);
}

/// A circular map pin: status-colored fill, white ring, white type icon.
/// Prominent (active) pins are bigger with a colored glow.
Future<BitmapDescriptor> _paintPin({
  required IconData icon,
  required Color color,
  required bool prominent,
}) async {
  final double size = prominent ? 150 : 116;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final center = Offset(size / 2, size / 2);
  final radius = size / 2 - (prominent ? 14 : 10);

  if (prominent) {
    canvas.drawCircle(
      center,
      radius + 10,
      Paint()
        ..color = color.withValues(alpha: 0.40)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
  }
  // drop shadow
  canvas.drawCircle(
    center.translate(0, 3),
    radius,
    Paint()
      ..color = Colors.black.withValues(alpha: 0.30)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
  );
  // fill
  canvas.drawCircle(center, radius, Paint()..color = color);
  // white ring
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = prominent ? 8 : 6,
  );
  // type icon
  final tp = TextPainter(textDirection: TextDirection.ltr)
    ..text = TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontSize: radius * 1.05,
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        color: Colors.white,
        height: 1.0,
      ),
    )
    ..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));

  final image = await recorder.endRecording().toImage(size.ceil(), size.ceil());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  // High-res bitmap shown small (~39px normal / ~50px active) and crisp.
  return BitmapDescriptor.bytes(data!.buffer.asUint8List(), imagePixelRatio: 3.0);
}

/// A simple "you are here" dot.
Future<BitmapDescriptor> _paintDot(Color color) async {
  const double size = 64;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final center = Offset(size / 2, size / 2);
  canvas.drawCircle(
    center,
    24,
    Paint()
      ..color = color.withValues(alpha: 0.30)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
  );
  canvas.drawCircle(center, 16, Paint()..color = Colors.white);
  canvas.drawCircle(center, 12, Paint()..color = color);
  final image = await recorder.endRecording().toImage(size.ceil(), size.ceil());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return BitmapDescriptor.bytes(data!.buffer.asUint8List(), imagePixelRatio: 3.0);
}
