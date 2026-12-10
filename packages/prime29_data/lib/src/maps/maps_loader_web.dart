import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

Future<bool>? _loading;

/// Web: inject the Maps JavaScript API once and wait for it.
Future<bool> ensureMapsLoaded(String apiKey) {
  if (apiKey.isEmpty) return Future.syncValue(false);
  return _loading ??= () {
    final done = Completer<bool>();
    final script = web.HTMLScriptElement()
      ..src =
          'https://maps.googleapis.com/maps/api/js'
          '?key=${Uri.encodeQueryComponent(apiKey)}'
      ..async = true
      ..onload = ((web.Event _) => done.complete(true)).toJS
      ..onerror = ((web.Event _) => done.complete(false)).toJS;
    web.document.head!.append(script);
    return done.future;
  }();
}
