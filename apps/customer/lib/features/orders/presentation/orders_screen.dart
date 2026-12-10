import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Orders tab. Live tracking and history arrive with the order lifecycle.
class OrdersScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => const AppScaffold(
    title: 'Orders',
    body: EmptyState(
      icon: Prime29Icons.orders,
      title: 'No orders yet',
      message: 'When you place an order, you can track it here.',
    ),
  );
}
