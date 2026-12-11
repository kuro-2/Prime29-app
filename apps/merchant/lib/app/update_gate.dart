import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Store page for this app; the `min_app_version` payload may override it
/// with `ios_url` / `android_url`.
const _androidStore =
    'https://play.google.com/store/apps/details?id=com.prime29.merchant';
const _iosStore = 'https://apps.apple.com/us/search?term=Prime29';

String get _platform =>
    defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

/// The store link when this build is below `min_app_version`, else null.
/// Web always runs the latest build; any lookup failure never blocks.
final FutureProvider<String?> updateRequiredProvider = FutureProvider<String?>((
  ref,
) async {
  if (kIsWeb) return null;
  try {
    final payload =
        (await ref.watch(appRepositoryProvider).minimumVersion()).valueOrNull;
    if (payload == null) return null;
    final info = await PackageInfo.fromPlatform();
    final below = isBelowMinimumBuild(
      build: int.tryParse(info.buildNumber) ?? 0,
      platform: _platform,
      payload: payload,
    );
    if (!below) return null;
    return payload['${_platform}_url'] as String? ??
        (_platform == 'ios' ? _iosStore : _androidStore);
  } on Object {
    return null;
  }
});

/// Shown instead of the app when this build is no longer supported.
class UpdateRequiredScreen extends StatelessWidget {
  const new({required this.storeUrl, super.key});

  final String storeUrl;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: EdgeInsets.all(context.space.s6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const EmptyState(
              title: 'Time for an update',
              message:
                  'This version of Prime29 for Restaurants is no longer '
                  'supported. Update to keep taking orders.',
              icon: Prime29Icons.info,
            ),
            PrimaryButton(
              label: 'Update now',
              onPressed: () => unawaited(
                launchUrl(
                  Uri.parse(storeUrl),
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
