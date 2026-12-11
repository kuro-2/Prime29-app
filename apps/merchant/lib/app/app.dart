import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/router.dart';
import 'package:merchant/app/update_gate.dart';
import 'package:prime29_ui/prime29_ui.dart';

class MerchantApp extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeUrl = ref.watch(updateRequiredProvider).value;
    return MaterialApp.router(
      title: 'Prime29 for Restaurants',
      debugShowCheckedModeBanner: false,
      theme: Prime29Theme.light(),
      darkTheme: Prime29Theme.dark(),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => storeUrl == null
          ? child ?? const SizedBox.shrink()
          : UpdateRequiredScreen(storeUrl: storeUrl),
    );
  }
}
