import 'dart:async';

import 'package:customer/app/providers.dart';
import 'package:customer/app/router.dart';
import 'package:customer/features/auth/application/auth_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Account: sign in / out. Profile, addresses, payments, notifications,
/// data export and account deletion are filled in later phases.
class AccountScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final s = context.space;
    return AppScaffold(
      title: 'Account',
      body: ListView(
        children: [
          SizedBox(height: s.s4),
          if (user == null)
            PrimaryButton(
              label: 'Sign in',
              onPressed: () => const SignInRoute().push<bool>(context),
            )
          else ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Prime29Icons.account),
              title: Text(
                (user.userMetadata?['full_name'] as String?) ??
                    user.email ??
                    user.phone ??
                    'Signed in',
              ),
            ),
            SizedBox(height: s.s4),
            SecondaryButton(
              label: 'Sign out',
              icon: Prime29Icons.signOut,
              onPressed: () => unawaited(
                ref.read(authControllerProvider.notifier).signOut(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
