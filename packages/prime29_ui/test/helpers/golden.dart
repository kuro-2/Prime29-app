import 'dart:async';

import 'package:alchemist/alchemist.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:prime29_ui/prime29_ui.dart';

/// Renders every scenario in light & dark at 100% and 200% text
/// (DESIGN.md §7: "golden test … light/dark, 100%/200% text").
void prime29GoldenTest(
  String description, {
  required String fileName,
  required Map<String, m.Widget Function()> scenarios,
  double width = 360,
}) {
  unawaited(
    goldenTest(
      description,
      fileName: fileName,
      pumpBeforeTest: pumpNTimes(3),
      builder: () => GoldenTestGroup(
        columns: 4,
        columnWidthBuilder: (_) => m.FixedColumnWidth(width + 32),
        children: [
          for (final entry in scenarios.entries)
            for (final (themeName, theme) in [
              ('light', Prime29Theme.light()),
              ('dark', Prime29Theme.dark()),
            ])
              for (final scale in const [1.0, 2.0])
                GoldenTestScenario(
                  name: '${entry.key} · $themeName · ${(scale * 100).round()}%',
                  child: _Frame(
                    theme: theme,
                    scale: scale,
                    width: width,
                    child: entry.value(),
                  ),
                ),
        ],
      ),
    ),
  );
}

class _Frame extends m.StatelessWidget {
  const new({
    required this.theme,
    required this.scale,
    required this.width,
    required this.child,
  });

  final m.ThemeData theme;
  final double scale;
  final double width;
  final m.Widget child;

  @override
  m.Widget build(m.BuildContext context) {
    final mq = m.MediaQuery.maybeOf(context) ?? const m.MediaQueryData();
    return m.MediaQuery(
      data: mq.copyWith(
        textScaler: m.TextScaler.linear(scale),
        disableAnimations: true,
      ),
      child: m.Theme(
        data: theme,
        child: m.Material(
          color: theme.scaffoldBackgroundColor,
          child: m.SizedBox(
            width: width,
            child: m.Padding(padding: const m.EdgeInsets.all(16), child: child),
          ),
        ),
      ),
    );
  }
}
