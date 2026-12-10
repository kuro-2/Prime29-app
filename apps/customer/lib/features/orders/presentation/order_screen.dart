import 'package:customer/app/router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Order confirmation. Phase P5 turns this into the live tracker.
class OrderScreen extends StatelessWidget {
  const new({required this.orderId, this.justPlaced = false, super.key});

  final String orderId;
  final bool justPlaced;

  @override
  Widget build(BuildContext context) => AppScaffold(
    title: 'Your order',
    body: EmptyState(
      icon: Prime29Icons.checkCircleFill,
      title: justPlaced ? 'Order placed!' : 'Order',
      message: "We've sent it to the restaurant. You'll get updates here.",
      actionLabel: 'Back to home',
      onAction: () => const HomeRoute().go(context),
    ),
  );
}
