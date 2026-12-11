import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';

/// Report chart palette (DESIGN.md §9.3): basil, ink, saffron — no rainbow.
List<Color> chartColors(BuildContext context) {
  final c = context.tokens;
  return [c.basil, c.ink, c.saffron];
}

/// A titled card holding one chart.
class ChartCard extends StatelessWidget {
  const new({
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(s.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: context.text.titleM)),
                ?trailing,
              ],
            ),
            if (subtitle case final sub?) ...[
              SizedBox(height: s.s1),
              Text(
                sub,
                style: context.text.bodyS.copyWith(
                  color: context.tokens.inkMuted,
                ),
              ),
            ],
            SizedBox(height: s.s4),
            child,
          ],
        ),
      ),
    );
  }
}

/// Vertical bars, e.g. sales by hour. [labels] may be sparse: only
/// non-empty labels are drawn under their bar.
class ColumnChart extends StatelessWidget {
  const new({
    required this.values,
    required this.semanticLabel,
    this.labels = const [],
    this.height,
    this.color,
    super.key,
  });

  final List<int> values;
  final List<String> labels;

  /// Plain-English summary read by screen readers.
  final String semanticLabel;
  final double? height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final c = context.tokens;
    final maxV = values.fold<int>(0, math.max);
    final barColor = color ?? c.basil;
    final h = height ?? s.s16 * 2;
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: h,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final v in values)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: s.s1 / 4),
                      child: Container(
                        height: maxV == 0
                            ? 0
                            : math.max(v == 0 ? 0 : s.s1 / 2, h * v / maxV),
                        decoration: BoxDecoration(
                          color: barColor,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(context.radius.xs / 2),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Container(height: 1, color: c.line),
          if (labels.isNotEmpty) ...[
            SizedBox(height: s.s1),
            Row(
              children: [
                for (var i = 0; i < values.length; i++)
                  Expanded(
                    child: i < labels.length && labels[i].isNotEmpty
                        // Sparse labels run past their slot into the
                        // empty ones after it.
                        ? Text(
                            labels[i],
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.visible,
                            style: context.text.labelS.copyWith(
                              color: c.inkMuted,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// One row per entry, bar length relative to the largest (top items).
class RankedBars extends StatelessWidget {
  const new({required this.entries, this.color, super.key});

  /// (label, value, formatted value).
  final List<(String, int, String)> entries;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final c = context.tokens;
    final maxV = entries.fold<int>(0, (m, e) => math.max(m, e.$2));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (label, value, display) in entries)
          Padding(
            padding: EdgeInsets.only(bottom: s.s3),
            child: Semantics(
              label: '$label, $display',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: context.text.bodyS,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: s.s2),
                      Text(display, style: context.text.label),
                    ],
                  ),
                  SizedBox(height: s.s1),
                  ClipRRect(
                    borderRadius: context.radius.rFull,
                    child: LinearProgressIndicator(
                      value: maxV == 0 ? 0 : value / maxV,
                      minHeight: s.s2,
                      color: color ?? c.ink,
                      backgroundColor: c.surfaceSunken,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// A single stacked bar with a legend (delivery vs pickup vs curbside).
class SplitBar extends StatelessWidget {
  const new({required this.segments, super.key});

  /// (label, value). Colors follow [chartColors].
  final List<(String, int)> segments;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final c = context.tokens;
    final colors = chartColors(context);
    final total = segments.fold<int>(0, (t, e) => t + e.$2);
    String pct(int v) => total == 0 ? '0%' : '${(v * 100 / total).round()}%';
    return Semantics(
      label: [for (final (l, v) in segments) '$l ${pct(v)}'].join(', '),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: context.radius.rFull,
            child: SizedBox(
              height: s.s3,
              child: total == 0
                  ? ColoredBox(color: c.surfaceSunken)
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < segments.length; i++)
                          if (segments[i].$2 > 0)
                            Expanded(
                              flex: segments[i].$2,
                              child: ColoredBox(
                                color: colors[i % colors.length],
                              ),
                            ),
                      ],
                    ),
            ),
          ),
          SizedBox(height: s.s3),
          Wrap(
            spacing: s.s4,
            runSpacing: s.s2,
            children: [
              for (var i = 0; i < segments.length; i++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: s.s3,
                      height: s.s3,
                      decoration: BoxDecoration(
                        color: colors[i % colors.length],
                        borderRadius: context.radius.rXs,
                      ),
                    ),
                    SizedBox(width: s.s2),
                    Flexible(
                      child: Text(
                        '${segments[i].$1} ${pct(segments[i].$2)}',
                        style: context.text.bodyS,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A small trend line (loyalty share over the range).
class Sparkline extends StatelessWidget {
  const new({
    required this.values,
    required this.semanticLabel,
    this.color,
    this.height,
    super.key,
  });

  final List<double> values;
  final String semanticLabel;
  final Color? color;
  final double? height;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    excludeSemantics: true,
    child: SizedBox(
      height: height ?? context.space.s10,
      width: double.infinity,
      child: CustomPaint(
        painter: _SparkPainter(
          values,
          color ?? context.tokens.saffron,
          context.tokens.line,
        ),
      ),
    ),
  );
}

class _SparkPainter extends CustomPainter {
  new(this.values, this.color, this.baseline);

  final List<double> values;
  final Color color;
  final Color baseline;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset(0, size.height - 0.5),
      Offset(size.width, size.height - 0.5),
      Paint()
        ..color = baseline
        ..strokeWidth = 1,
    );
    if (values.length < 2) return;
    final maxV = values.fold<double>(0, math.max);
    final minV = values.fold<double>(maxV, math.min);
    final span = (maxV - minV) == 0 ? 1.0 : maxV - minV;
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final y = size.height - 2 - (size.height - 4) * (values[i] - minV) / span;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SparkPainter old) =>
      old.values != values || old.color != color;
}
