/// Mobile/non-web stub — never used at runtime (guarded by kIsWeb), but needed
/// so the app compiles on platforms without dart:html / package:web.
Future<({double? lat, double? lng, int? error})> webGetPosition() async =>
    (lat: null, lng: null, error: -1);
