import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Team sign-in: email + password, or a 6-digit code by email (which also
/// creates the account for a new restaurant owner). PRD §5.1.
class SignInScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

enum _Mode { password, code }

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String _code = '';
  _Mode _mode = _Mode.password;
  bool _codeSent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _emailOk => RegExp(r'^\S+@\S+\.\S+$').hasMatch(_email.text.trim());

  Future<void> _submit() async {
    final auth = ref.read(authRepositoryProvider);
    final email = _email.text.trim();
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = switch ((_mode, _codeSent)) {
      (_Mode.password, _) => await auth.signInWithPassword(
        email,
        _password.text,
      ),
      (_Mode.code, false) => await auth.sendEmailCode(email),
      (_Mode.code, true) => await auth.verifyEmailCode(email, _code),
    };
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = res.failureOrNull?.message;
      if (res.isOk && _mode == _Mode.code && !_codeSent) _codeSent = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final t = context.text;
    final ready =
        _emailOk &&
        switch ((_mode, _codeSent)) {
          (_Mode.password, _) => _password.text.isNotEmpty,
          (_Mode.code, false) => true,
          (_Mode.code, true) => _code.length == 6,
        };
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(s.s6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Prime29 for restaurants', style: t.displayS),
                    SizedBox(height: s.s2),
                    Text(
                      'Sign in to run orders, your menu and your store.',
                      style: t.bodyL.copyWith(color: context.tokens.inkMuted),
                    ),
                    SizedBox(height: s.s6),
                    SegmentedSwitch<_Mode>(
                      value: _mode,
                      onChanged: (m) => setState(() {
                        _mode = m;
                        _codeSent = false;
                        _error = null;
                      }),
                      options: const [
                        SegmentOption(value: _Mode.password, label: 'Password'),
                        SegmentOption(value: _Mode.code, label: 'Email code'),
                      ],
                    ),
                    SizedBox(height: s.s4),
                    Prime29TextField(
                      label: 'Work email',
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      enabled: !_codeSent,
                      onChanged: (_) => setState(() {}),
                    ),
                    SizedBox(height: s.s3),
                    if (_mode == _Mode.password)
                      Prime29TextField(
                        label: 'Password',
                        controller: _password,
                        obscureText: true,
                        autofillHints: const [AutofillHints.password],
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => ready ? _submit() : null,
                      )
                    else if (_codeSent) ...[
                      Text(
                        'We sent a 6-digit code to ${_email.text.trim()}.',
                        style: t.bodyM,
                      ),
                      SizedBox(height: s.s3),
                      OtpField(
                        onCompleted: (code) {
                          setState(() => _code = code);
                          unawaited(_submit());
                        },
                      ),
                    ],
                    if (_error != null) ...[
                      SizedBox(height: s.s3),
                      InfoBanner(tone: Tone.error, message: _error!),
                    ],
                    SizedBox(height: s.s5),
                    PrimaryButton(
                      label: switch ((_mode, _codeSent)) {
                        (_Mode.password, _) => 'Sign in',
                        (_Mode.code, false) => 'Email me a code',
                        (_Mode.code, true) => 'Verify and sign in',
                      },
                      loading: _busy,
                      onPressed: ready && !_busy ? _submit : null,
                    ),
                    if (_mode == _Mode.code) ...[
                      SizedBox(height: s.s3),
                      Text(
                        'New restaurant? Use the email code to create your '
                        'account, then set up your store.',
                        style: t.bodyS.copyWith(color: context.tokens.inkMuted),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
