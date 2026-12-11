/// Force update (P10): the `min_app_version` feature flag carries the lowest
/// build each platform still supports, e.g. `{"ios": 12, "android": 12}`.
///
/// Returns true when [build] is older than the minimum for [platform]. A
/// missing or malformed payload never blocks anyone.
bool isBelowMinimumBuild({
  required int build,
  required String platform,
  required Map<String, dynamic>? payload,
}) {
  final min = payload?[platform];
  final minBuild = switch (min) {
    final int n => n,
    final num n => n.toInt(),
    final String s => int.tryParse(s),
    _ => null,
  };
  if (minBuild == null || build <= 0) return false;
  return build < minBuild;
}
