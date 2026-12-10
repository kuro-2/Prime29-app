import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Rewards tab. Points, tiers and the catalog arrive with loyalty.
class RewardsScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => const AppScaffold(
    title: 'Rewards',
    body: EmptyState(
      icon: Prime29Icons.rewards,
      title: 'Earn on every order',
      message: 'Join a restaurant’s rewards program to collect points.',
    ),
  );
}
