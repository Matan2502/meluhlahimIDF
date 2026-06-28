import 'dart:async';
import 'dart:js_interop';
import 'package:web/web.dart' as web;

/// Calls the browser's NATIVE geolocation API directly — this is what triggers
/// the browser's location permission prompt (bypassing geolocator_web, which
/// fails to prompt in some browsers). Returns (lat,lng) on success, or an
/// error code (1=permission denied, 2=position unavailable, 3=timeout).
Future<({double? lat, double? lng, int? error})> webGetPosition() {
  final c = Completer<({double? lat, double? lng, int? error})>();
  try {
    web.window.navigator.geolocation.getCurrentPosition(
      ((web.GeolocationPosition p) {
        c.complete((lat: p.coords.latitude, lng: p.coords.longitude, error: null));
      }).toJS,
      ((web.GeolocationPositionError e) {
        c.complete((lat: null, lng: null, error: e.code));
      }).toJS,
      web.PositionOptions(enableHighAccuracy: false, timeout: 12000),
    );
  } catch (_) {
    c.complete((lat: null, lng: null, error: 2));
  }
  return c.future;
}
