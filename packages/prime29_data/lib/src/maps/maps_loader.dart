/// Makes Google Maps usable: on web it injects the Maps JavaScript API once
/// (key from GOOGLE_MAPS_API_KEY); on iOS/Android the key is native config.
/// Returns false when there's no key, so screens show their fallback.
library;

export 'maps_loader_stub.dart'
    if (dart.library.js_interop) 'maps_loader_web.dart';
