import 'dart:math' as math;

/// A point as (lat, lng) degrees.
typedef LatLngPoint = (double, double);

/// A point on the local plane, in miles east (x) and north (y) of a center.
typedef MilesPoint = (double, double);

const _milesPerDegreeLat = 69.0;

double _milesPerDegreeLng(double lat) =>
    _milesPerDegreeLat * math.cos(lat * math.pi / 180);

/// Equirectangular projection around [center]; accurate to well under 1%
/// at delivery distances (< 30 miles).
MilesPoint toMiles(LatLngPoint center, LatLngPoint p) => (
  (p.$2 - center.$2) * _milesPerDegreeLng(center.$1),
  (p.$1 - center.$1) * _milesPerDegreeLat,
);

LatLngPoint fromMiles(LatLngPoint center, MilesPoint m) => (
  center.$1 + m.$2 / _milesPerDegreeLat,
  center.$2 + m.$1 / _milesPerDegreeLng(center.$1),
);

/// A circle as a polygon (for drawing a radius zone on the map).
List<LatLngPoint> circlePoints(
  LatLngPoint center,
  double miles, {
  int segments = 48,
}) => [
  for (var i = 0; i < segments; i++)
    fromMiles(center, (
      miles * math.cos(2 * math.pi * i / segments),
      miles * math.sin(2 * math.pi * i / segments),
    )),
];

/// Drops the closing point if the ring repeats its first point.
List<LatLngPoint> openRing(List<LatLngPoint> ring) =>
    ring.length > 1 && ring.first == ring.last
    ? ring.sublist(0, ring.length - 1)
    : ring;

/// Area in square miles (shoelace on the local plane).
double areaSquareMiles(List<LatLngPoint> ring) {
  final pts = openRing(ring);
  if (pts.length < 3) return 0;
  final c = pts.first;
  final m = [for (final p in pts) toMiles(c, p)];
  var sum = 0.0;
  for (var i = 0; i < m.length; i++) {
    final a = m[i];
    final b = m[(i + 1) % m.length];
    sum += a.$1 * b.$2 - b.$1 * a.$2;
  }
  return sum.abs() / 2;
}

bool _segmentsCross(
  MilesPoint p1,
  MilesPoint p2,
  MilesPoint q1,
  MilesPoint q2,
) {
  double cross(MilesPoint o, MilesPoint a, MilesPoint b) =>
      (a.$1 - o.$1) * (b.$2 - o.$2) - (a.$2 - o.$2) * (b.$1 - o.$1);
  final d1 = cross(q1, q2, p1);
  final d2 = cross(q1, q2, p2);
  final d3 = cross(p1, p2, q1);
  final d4 = cross(p1, p2, q2);
  return ((d1 > 0 && d2 < 0) || (d1 < 0 && d2 > 0)) &&
      ((d3 > 0 && d4 < 0) || (d3 < 0 && d4 > 0));
}

/// Whether any two non-adjacent edges cross (the server rejects these).
bool selfIntersects(List<LatLngPoint> ring) {
  final pts = openRing(ring);
  final n = pts.length;
  if (n < 4) return false;
  final c = pts.first;
  final m = [for (final p in pts) toMiles(c, p)];
  for (var i = 0; i < n; i++) {
    for (var j = i + 1; j < n; j++) {
      // Skip edges that share a vertex.
      if (j == i + 1 || (i == 0 && j == n - 1)) continue;
      if (_segmentsCross(m[i], m[(i + 1) % n], m[j], m[(j + 1) % n])) {
        return true;
      }
    }
  }
  return false;
}

/// Ray casting: is [p] inside the polygon?
bool containsPoint(List<LatLngPoint> ring, LatLngPoint p) {
  final pts = openRing(ring);
  var inside = false;
  for (var i = 0, j = pts.length - 1; i < pts.length; j = i++) {
    final a = pts[i];
    final b = pts[j];
    if ((a.$1 > p.$1) != (b.$1 > p.$1) &&
        p.$2 < (b.$2 - a.$2) * (p.$1 - a.$1) / (b.$1 - a.$1) + a.$2) {
      inside = !inside;
    }
  }
  return inside;
}

/// Farthest distance (miles) from [center] to any vertex: used to frame
/// the map around a zone.
double reachMiles(LatLngPoint center, List<LatLngPoint> ring) {
  var best = 0.0;
  for (final p in ring) {
    final m = toMiles(center, p);
    best = math.max(best, math.sqrt(m.$1 * m.$1 + m.$2 * m.$2));
  }
  return best;
}

/// Validation message for a drawn zone, or null when it can be saved.
String? zoneProblem(List<LatLngPoint> ring) {
  final pts = openRing(ring);
  if (pts.length < 3) return 'Tap the map to add at least 3 corners.';
  if (selfIntersects(pts)) return 'That shape crosses itself. Redraw it.';
  if (areaSquareMiles(pts) < 0.01) return 'That zone is too small.';
  return null;
}
