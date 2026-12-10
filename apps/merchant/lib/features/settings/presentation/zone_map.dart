import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:material_ui/material_ui.dart';
import 'package:merchant/features/settings/domain/zone_geometry.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// The map inside [ZoneMapEditor]: shows the store, the radius circle or
/// the polygon; in polygon mode a tap adds a corner and corners drag.
/// Uses Google Maps when a key is configured, else a plotted fallback.
class ZoneMap extends ConsumerWidget {
  const new({
    required this.store,
    required this.mode,
    required this.miles,
    required this.points,
    required this.onPointsChanged,
    this.others = const [],
    super.key,
  });

  final LatLngPoint store;
  final ZoneMode mode;
  final double miles;
  final List<LatLngPoint> points;
  final ValueChanged<List<LatLngPoint>> onPointsChanged;

  /// Other zones of this store, drawn faintly for reference.
  final List<List<LatLngPoint>> others;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ready = ref.watch(mapsReadyProvider).value ?? false;
    return Semantics(
      label: mode == ZoneMode.radius
          ? 'Delivery radius map, ${miles.toStringAsFixed(1)} miles'
          : 'Delivery zone map with ${points.length} corners',
      child: ready ? _GoogleZoneMap(zone: this) : _PlottedZoneMap(zone: this),
    );
  }
}

// ------------------------------------------------------------ Google Maps

class _GoogleZoneMap extends StatelessWidget {
  const new({required this.zone});

  final ZoneMap zone;

  gm.LatLng _ll(LatLngPoint p) => gm.LatLng(p.$1, p.$2);

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final z = zone;
    final reach = math.max(
      z.mode == ZoneMode.radius ? z.miles : reachMiles(z.store, z.points),
      1,
    );
    // ~zoom 13 shows 2 miles across a tablet pane; one level per doubling.
    final zoom = 13 - math.log(reach / 1.5) / math.ln2;
    return gm.GoogleMap(
      initialCameraPosition: gm.CameraPosition(
        target: _ll(z.store),
        zoom: zoom.clamp(8, 16).toDouble(),
      ),
      myLocationButtonEnabled: false,
      mapToolbarEnabled: false,
      onTap: z.mode == ZoneMode.polygon
          ? (p) => z.onPointsChanged([...z.points, (p.latitude, p.longitude)])
          : null,
      circles: {
        if (z.mode == ZoneMode.radius)
          gm.Circle(
            circleId: const gm.CircleId('radius'),
            center: _ll(z.store),
            radius: z.miles * 1609.344,
            strokeColor: c.tomato,
            strokeWidth: 2,
            fillColor: c.tomato.withValues(alpha: 0.12),
          ),
      },
      polygons: {
        for (final (i, o) in z.others.indexed)
          gm.Polygon(
            polygonId: gm.PolygonId('other$i'),
            points: [for (final p in o) _ll(p)],
            strokeColor: c.inkSubtle,
            strokeWidth: 1,
            fillColor: c.inkSubtle.withValues(alpha: 0.06),
          ),
        if (z.mode == ZoneMode.polygon && z.points.length >= 3)
          gm.Polygon(
            polygonId: const gm.PolygonId('zone'),
            points: [for (final p in z.points) _ll(p)],
            strokeColor: c.tomato,
            strokeWidth: 2,
            fillColor: c.tomato.withValues(alpha: 0.12),
          ),
      },
      markers: {
        gm.Marker(
          markerId: const gm.MarkerId('store'),
          position: _ll(z.store),
          infoWindow: const gm.InfoWindow(title: 'Your store'),
        ),
        if (z.mode == ZoneMode.polygon)
          for (final (i, p) in z.points.indexed)
            gm.Marker(
              markerId: gm.MarkerId('corner$i'),
              position: _ll(p),
              draggable: true,
              icon: gm.BitmapDescriptor.defaultMarkerWithHue(
                gm.BitmapDescriptor.hueAzure,
              ),
              onDragEnd: (to) => z.onPointsChanged(
                [...z.points]..[i] = (to.latitude, to.longitude),
              ),
            ),
      },
    );
  }
}

// --------------------------------------------------- plotted fallback map

/// Without a Maps key: a grid in miles around the store. Tap to add a
/// corner, drag a corner to move it.
class _PlottedZoneMap extends StatefulWidget {
  const new({required this.zone});

  final ZoneMap zone;

  @override
  State<_PlottedZoneMap> createState() => _PlottedZoneMapState();
}

class _PlottedZoneMapState extends State<_PlottedZoneMap> {
  int? _dragging;

  ZoneMap get z => widget.zone;

  /// Miles shown from the center to the nearest edge.
  double get _span {
    final reach = z.mode == ZoneMode.radius
        ? z.miles
        : reachMiles(z.store, z.points);
    return math.max(2, reach * 1.25);
  }

  Offset _toPx(LatLngPoint p, Size size) {
    final m = toMiles(z.store, p);
    final scale = size.shortestSide / 2 / _span;
    return size.center(Offset.zero) + Offset(m.$1 * scale, -m.$2 * scale);
  }

  LatLngPoint _fromPx(Offset o, Size size) {
    final scale = size.shortestSide / 2 / _span;
    final d = o - size.center(Offset.zero);
    return fromMiles(z.store, (d.dx / scale, -d.dy / scale));
  }

  int? _hit(Offset o, Size size) {
    final r = context.space.touchTarget / 2;
    for (final (i, p) in z.points.indexed) {
      if ((_toPx(p, size) - o).distance <= r) return i;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final polygon = z.mode == ZoneMode.polygon;
        return GestureDetector(
          onTapUp: polygon
              ? (d) {
                  if (_hit(d.localPosition, size) != null) return;
                  z.onPointsChanged([
                    ...z.points,
                    _fromPx(d.localPosition, size),
                  ]);
                }
              : null,
          onPanStart: polygon
              ? (d) => _dragging = _hit(d.localPosition, size)
              : null,
          onPanUpdate: polygon
              ? (d) {
                  final i = _dragging;
                  if (i == null) return;
                  z.onPointsChanged(
                    [...z.points]..[i] = _fromPx(d.localPosition, size),
                  );
                }
              : null,
          onPanEnd: (_) => _dragging = null,
          child: ClipRRect(
            borderRadius: context.radius.rM,
            child: CustomPaint(
              size: size,
              painter: _ZonePainter(
                grid: c.line,
                ink: c.ink,
                accent: c.tomato,
                muted: c.inkSubtle,
                paper: c.surfaceSunken,
                span: _span,
                store: _toPx(z.store, size),
                circleRadius: z.mode == ZoneMode.radius
                    ? z.miles * size.shortestSide / 2 / _span
                    : null,
                polygon: polygon
                    ? [for (final p in z.points) _toPx(p, size)]
                    : const [],
                others: [
                  for (final o in z.others) [for (final p in o) _toPx(p, size)],
                ],
                cornerRadius: context.space.s2,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ZonePainter extends CustomPainter {
  new({
    required this.grid,
    required this.ink,
    required this.accent,
    required this.muted,
    required this.paper,
    required this.span,
    required this.store,
    required this.circleRadius,
    required this.polygon,
    required this.others,
    required this.cornerRadius,
  });

  final Color grid;
  final Color ink;
  final Color accent;
  final Color muted;
  final Color paper;
  final double span;
  final Offset store;
  final double? circleRadius;
  final List<Offset> polygon;
  final List<List<Offset>> others;
  final double cornerRadius;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = paper);
    // One grid line per mile.
    final perMile = size.shortestSide / 2 / span;
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    final center = size.center(Offset.zero);
    for (var m = 0.0; m * perMile < size.longestSide; m++) {
      for (final sign in const [1, -1]) {
        final dx = center.dx + sign * m * perMile;
        final dy = center.dy + sign * m * perMile;
        canvas
          ..drawLine(Offset(dx, 0), Offset(dx, size.height), gridPaint)
          ..drawLine(Offset(0, dy), Offset(size.width, dy), gridPaint);
      }
    }
    Path path(List<Offset> pts) => Path()..addPolygon(pts, true);
    for (final o in others) {
      if (o.length < 3) continue;
      canvas.drawPath(
        path(o),
        Paint()
          ..color = muted
          ..style = PaintingStyle.stroke,
      );
    }
    final fill = Paint()..color = accent.withValues(alpha: 0.14);
    final stroke = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    if (circleRadius case final r?) {
      canvas
        ..drawCircle(store, r, fill)
        ..drawCircle(store, r, stroke);
    }
    if (polygon.length >= 3) {
      canvas
        ..drawPath(path(polygon), fill)
        ..drawPath(path(polygon), stroke);
    } else if (polygon.length == 2) {
      canvas.drawLine(polygon[0], polygon[1], stroke);
    }
    for (final p in polygon) {
      canvas
        ..drawCircle(p, cornerRadius, Paint()..color = paper)
        ..drawCircle(p, cornerRadius, stroke);
    }
    canvas.drawCircle(store, cornerRadius * 1.5, Paint()..color = ink);
  }

  @override
  bool shouldRepaint(_ZonePainter old) =>
      old.circleRadius != circleRadius ||
      old.polygon != polygon ||
      old.span != span ||
      old.store != store ||
      old.others != others ||
      old.accent != accent;
}
