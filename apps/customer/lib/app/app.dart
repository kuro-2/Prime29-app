import 'dart:async';

import 'package:customer/app/providers.dart';
import 'package:customer/app/router.dart';
import 'package:customer/app/update_gate.dart';
import 'package:customer/features/notifications/push_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

class CustomerApp extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<CustomerApp> createState() => _CustomerAppState();
}

class _CustomerAppState extends ConsumerState<CustomerApp> {
  @override
  void initState() {
    super.initState();
    unawaited(ref.read(pushServiceProvider).init());
  }

  @override
  Widget build(BuildContext context) {
    // Tie this device's push token to whoever signs in.
    ref.listen(currentUserProvider, (prev, next) {
      if (next != null && prev?.id != next.id) {
        unawaited(ref.read(pushServiceProvider).onSignedIn());
        ref.read(analyticsProvider).identify(next.id);
      }
      if (next == null && prev != null) ref.read(analyticsProvider).reset();
    });
    final storeUrl = ref.watch(updateRequiredProvider).value;
    return MaterialApp.router(
      title: 'Prime29',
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
