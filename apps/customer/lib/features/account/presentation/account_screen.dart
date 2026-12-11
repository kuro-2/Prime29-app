import 'dart:async';
import 'dart:convert';

import 'package:customer/app/providers.dart';
import 'package:customer/app/router.dart';
import 'package:customer/features/account/application/account_controller.dart';
import 'package:customer/features/auth/application/auth_controller.dart';
import 'package:customer/features/rewards/application/rewards_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Account: who you are, what we may send you (TCPA / CAN-SPAM consent),
/// your data (CCPA export) and "Delete my account" (App Store 5.1.1(v)).
class AccountScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final s = context.space;
    if (user == null) {
      return AppScaffold(
        title: 'Account',
        body: ListView(
          children: [
            SizedBox(height: s.s4),
            const EmptyState(
              title: 'Sign in to see your account',
              message: 'Track orders, earn rewards and save your addresses.',
              icon: Prime29Icons.account,
            ),
            PrimaryButton(
              label: 'Sign in',
              onPressed: () => const SignInRoute().push<bool>(context),
            ),
            SizedBox(height: s.s6),
            const _Legal(),
          ],
        ),
      );
    }
    final profile = ref.watch(myProfileProvider).value;
    return AppScaffold(
      title: 'Account',
      body: ListView(
        children: [
          SizedBox(height: s.s2),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Prime29Icons.account),
            title: Text(
              profile?.fullName ??
                  (user.userMetadata?['full_name'] as String?) ??
                  user.email ??
                  user.phone ??
                  'Signed in',
            ),
            subtitle: Text(user.email ?? user.phone ?? ''),
          ),
          if (profile != null) _Consent(profile: profile),
          const SectionHeader(title: 'Your data'),
          const _Privacy(),
          SizedBox(height: s.s4),
          SecondaryButton(
            label: 'Sign out',
            icon: Prime29Icons.signOut,
            onPressed: () =>
                unawaited(ref.read(authControllerProvider.notifier).signOut()),
          ),
          SizedBox(height: s.s6),
          const _Legal(),
          SizedBox(height: s.s6),
        ],
      ),
    );
  }
}

class _Consent extends ConsumerWidget {
  const new({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> save(Profile Function(Profile) change) async {
      final error = await ref.read(accountControllerProvider).update(change);
      if (error != null && context.mounted) {
        showPrime29Snackbar(context, error);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(
          title: 'Notifications',
          subtitle: 'Order updates by push are always on.',
        ),
        ToggleRow(
          label: 'Order updates by text',
          help:
              'Texts about your orders. Msg & data rates may apply. '
              'Reply STOP to opt out.',
          value: profile.smsTransactional,
          onChanged: (v) =>
              unawaited(save((p) => p.copyWith(smsTransactional: v))),
        ),
        ToggleRow(
          label: 'Deals by push',
          value: profile.marketingPush,
          onChanged: (v) =>
              unawaited(save((p) => p.copyWith(marketingPush: v))),
        ),
        ToggleRow(
          label: 'Deals by email',
          help: 'Every email has an unsubscribe link.',
          value: profile.marketingEmail,
          onChanged: (v) =>
              unawaited(save((p) => p.copyWith(marketingEmail: v))),
        ),
        ToggleRow(
          label: 'Deals by text',
          help:
              'Up to 4 marketing texts a month. Consent is not a condition '
              'of purchase. Reply STOP to opt out.',
          value: profile.marketingSms,
          onChanged: (v) => unawaited(save((p) => p.copyWith(marketingSms: v))),
        ),
      ],
    );
  }
}

class _Privacy extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_Privacy> createState() => _PrivacyState();
}

class _PrivacyState extends ConsumerState<_Privacy> {
  bool _exporting = false;
  bool _deleting = false;

  Future<void> _export() async {
    setState(() => _exporting = true);
    final res = await ref.read(accountControllerProvider).exportData();
    if (!mounted) return;
    setState(() => _exporting = false);
    switch (res) {
      case Err(:final failure):
        showPrime29Snackbar(context, failure.message);
      case Ok(:final value):
        final name = exportFileName(ref.read(clockProvider)());
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(
                utf8.encode(value),
                mimeType: 'application/json',
                name: name,
              ),
            ],
            fileNameOverrides: [name],
            subject: 'Your Prime29 data',
          ),
        );
    }
  }

  Future<void> _delete() async {
    final controller = ref.read(accountControllerProvider);
    setState(() => _deleting = true);
    final problem = await controller.deletionProblem();
    if (!mounted) return;
    setState(() => _deleting = false);
    if (problem != null) {
      showPrime29Snackbar(context, problem);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog.adaptive(
        title: const Text('Delete your account?'),
        content: const Text(
          'This deletes your profile, saved addresses, rewards points and '
          'saved cards. It can’t be undone. Restaurants keep a record '
          'of past orders without your name or address.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep account'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _deleting = true);
    final error = await controller.deleteAccount();
    if (!mounted) return;
    setState(() => _deleting = false);
    showPrime29Snackbar(context, error ?? 'Your account has been deleted.');
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Prime29Icons.share),
        title: const Text('Download my data'),
        subtitle: const Text('A copy of your orders, rewards and profile.'),
        trailing: _exporting ? const _Busy() : null,
        onTap: _exporting ? null : () => unawaited(_export()),
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Prime29Icons.delete),
        title: const Text('Delete my account'),
        trailing: _deleting ? const _Busy() : null,
        onTap: _deleting ? null : () => unawaited(_delete()),
      ),
    ],
  );
}

class _Legal extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: context.space.s4,
    children: [
      QuietButton(
        label: 'Privacy policy',
        onPressed: () => unawaited(launchUrl(Uri.parse(privacyPolicyUrl))),
      ),
      QuietButton(
        label: 'Terms',
        onPressed: () => unawaited(launchUrl(Uri.parse(termsUrl))),
      ),
    ],
  );
}

class _Busy extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: context.space.s5,
    child: const CircularProgressIndicator.adaptive(),
  );
}
