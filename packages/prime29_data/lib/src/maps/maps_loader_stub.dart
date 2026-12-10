/// iOS/Android: the SDK reads the key from native config (see SETUP.md).
Future<bool> ensureMapsLoaded(String apiKey) async => apiKey.isNotEmpty;
