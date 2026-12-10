import 'package:material_ui/material_ui.dart' as m;
import 'package:prime29_ui/prime29_ui.dart';
import 'package:prime29_widgetbook/use_cases.dart';
import 'package:widgetbook/widgetbook.dart';

void main() => m.runApp(const Prime29Widgetbook());

/// Design-system catalog. Run with:
/// `flutter run -d chrome` inside packages/prime29_ui/widgetbook.
class Prime29Widgetbook extends m.StatelessWidget {
  const new({this.initialRoute = '/', super.key});

  final String initialRoute;

  @override
  m.Widget build(m.BuildContext context) {
    return Widgetbook(
      initialRoute: initialRoute,
      directories: directories,
      // Widgetbook's default WidgetsApp builder asserts on Flutter 3.50, and
      // `package:flutter/material.dart` (used by Widgetbook) is a separate
      // library from material_ui, so the workbench runs in a material_ui app.
      appBuilder: (context, child) =>
          m.MaterialApp(debugShowCheckedModeBanner: false, home: child),
      addons: [
        TextScaleAddon(max: 2),
        ThemeAddon<m.ThemeData>(
          themes: [
            WidgetbookTheme(name: 'Light', data: Prime29Theme.light()),
            WidgetbookTheme(name: 'Dark', data: Prime29Theme.dark()),
          ],
          themeBuilder: (context, theme, child) => m.Theme(
            data: theme,
            child: m.Scaffold(
              body: m.Center(
                child: m.SingleChildScrollView(
                  padding: const m.EdgeInsets.all(24),
                  child: m.ConstrainedBox(
                    constraints: const m.BoxConstraints(maxWidth: 420),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
