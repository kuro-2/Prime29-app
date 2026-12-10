import 'package:material_ui/material_ui.dart';

/// Temporary launch screen used until the real screens land (P1+).
///
/// Uses only theme values so it stays on-brand once `Prime29Theme` exists.
class Prime29Placeholder extends StatelessWidget {
  const new({required this.title, required this.subtitle, super.key});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: theme.textTheme.headlineMedium),
              Text(subtitle, style: theme.textTheme.bodyLarge),
            ],
          ),
        ),
      ),
    );
  }
}
