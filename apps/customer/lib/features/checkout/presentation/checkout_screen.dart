import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Checkout (server quote, tip, payment) is built on the pricing functions.
class CheckoutScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => const AppScaffold(
    title: 'Checkout',
    body: EmptyState(
      icon: Prime29Icons.bag,
      title: 'Checkout is on its way',
      message: 'Payment and order placement are being set up.',
    ),
  );
}
