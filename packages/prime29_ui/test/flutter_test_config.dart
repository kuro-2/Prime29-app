import 'dart:async';

import 'package:alchemist/alchemist.dart';

/// Only CI goldens (text rendered as blocks) so snapshots are identical on
/// Windows, macOS and Linux CI.
Future<void> testExecutable(FutureOr<void> Function() testMain) {
  return AlchemistConfig.runWithConfig(
    config: const AlchemistConfig(
      platformGoldensConfig: PlatformGoldensConfig(enabled: false),
    ),
    run: () async {
      await testMain();
    },
  );
}
