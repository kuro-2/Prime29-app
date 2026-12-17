import 'dart:async';

import 'package:customer/app/bootstrap.dart';
import 'package:customer/features/auth/application/auth_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

enum _Step { choose, phone, phoneCode, email, emailCode, demo }

/// Sign in with Apple, Google, phone (SMS code) or email code (PRD §4.1).
/// Pops `true` when signed in.
class SignInScreen extends ConsumerStatefulWidget {
  const new({this.reason, super.key});

  final String? reason;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  _Step _step = _Step.choose;
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  String? _e164;
  bool _smsConsent = false;

  @override
  void dispose() {
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  AuthController get _auth => ref.read(authControllerProvider.notifier);

  Future<void> _handle(Future<Result<void>> action, {_Step? next}) async {
    setState(() => _error = null);
    final result = await action;
    if (!mounted) return;
    result.when(
      ok: (_) {
        if (next != null) {
          setState(() => _step = next);
        } else {
          Navigator.of(context).pop(true);
        }
      },
      err: (f) => setState(() => _error = f.message),
    );
  }

  Future<void> _social(Future<Result<void>> action) async {
    setState(() => _error = null);
    final result = await action;
    if (!mounted) return;
    result.when(
      ok: (_) {
        // Cancelled flows return Ok without a session: stay here.
        if (ref.read(supabaseClientProvider).auth.currentUser != null) {
          Navigator.of(context).pop(true);
        }
      },
      err: (f) => setState(() => _error = f.message),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final c = context.tokens;
    final busy = ref.watch(authControllerProvider);
    final config = ref.watch(appConfigProvider);
    final isApple =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;

    final body = switch (_step) {
      _Step.choose => [
        if (isApple)
          PrimaryButton(
            label: 'Continue with Apple',
            onPressed: busy ? null : () => _social(_auth.signInWithApple()),
          ),
        if (isApple) SizedBox(height: s.s3),
        SecondaryButton(
          label: 'Continue with Google',
          onPressed: busy || !googleSignInConfigured
              ? null
              : () => _social(_auth.signInWithGoogle()),
        ),
        SizedBox(height: s.s3),
        SecondaryButton(
          label: 'Continue with phone',
          icon: Prime29Icons.phone,
          onPressed: () => setState(() => _step = _Step.phone),
        ),
        SizedBox(height: s.s3),
        Center(
          child: QuietButton(
            label: 'Use email instead',
            onPressed: () => setState(() => _step = _Step.email),
          ),
        ),
        if (!config.isProd)
          Center(
            child: QuietButton(
              label: 'Email & password (dev only)',
              onPressed: () => setState(() {
                _step = _Step.demo;
                _email.text = 'customer@prime29.test';
              }),
            ),
          ),
      ],
      _Step.phone => [
        PhoneField(controller: _phone, error: _error),
        SizedBox(height: s.s3),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _smsConsent,
          onChanged: (v) => setState(() => _smsConsent = v ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(
            'Text me a sign-in code. Message and data rates may apply. '
            'Reply STOP to opt out.',
            style: context.text.bodyS,
          ),
        ),
        SizedBox(height: s.s3),
        PrimaryButton(
          label: 'Send code',
          loading: busy,
          onPressed: busy || !_smsConsent
              ? null
              : () {
                  final e164 = toE164(_phone.text);
                  if (e164 == null) {
                    setState(
                      () => _error = 'Enter a 10-digit US phone number.',
                    );
                    return;
                  }
                  _e164 = e164;
                  unawaited(
                    _handle(_auth.sendPhoneCode(e164), next: _Step.phoneCode),
                  );
                },
        ),
      ],
      _Step.phoneCode => [
        Text(
          'Enter the 6-digit code we sent to ${_phone.text}.',
          style: context.text.bodyM,
        ),
        SizedBox(height: s.s4),
        OtpField(
          error: _error,
          onCompleted: (code) =>
              unawaited(_handle(_auth.verifyPhoneCode(_e164!, code))),
        ),
        SizedBox(height: s.s3),
        Center(
          child: QuietButton(
            label: 'Send a new code',
            onPressed: () => unawaited(_handle(_auth.sendPhoneCode(_e164!))),
          ),
        ),
      ],
      _Step.email => [
        Prime29TextField(
          label: 'Email',
          controller: _email,
          error: _error,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
        ),
        SizedBox(height: s.s4),
        PrimaryButton(
          label: 'Email me a code',
          loading: busy,
          onPressed: busy
              ? null
              : () => unawaited(
                  _handle(
                    _auth.sendEmailCode(_email.text.trim()),
                    next: _Step.emailCode,
                  ),
                ),
        ),
      ],
      _Step.emailCode => [
        Text(
          'Enter the 6-digit code we sent to ${_email.text.trim()}.',
          style: context.text.bodyM,
        ),
        SizedBox(height: s.s4),
        OtpField(
          error: _error,
          onCompleted: (code) => unawaited(
            _handle(_auth.verifyEmailCode(_email.text.trim(), code)),
          ),
        ),
      ],
      _Step.demo => [
        Prime29TextField(label: 'Email', controller: _email),
        SizedBox(height: s.s3),
        Prime29TextField(
          label: 'Password',
          controller: _password,
          obscureText: true,
          error: _error,
        ),
        SizedBox(height: s.s4),
        PrimaryButton(
          label: 'Sign in',
          loading: busy,
          onPressed: busy
              ? null
              : () => unawaited(
                  _handle(
                    _auth.signInWithPassword(
                      _email.text.trim(),
                      _password.text,
                    ),
                  ),
                ),
        ),
      ],
    };

    void back() {
      if (_step == _Step.choose) {
        Navigator.of(context).pop(false);
      } else {
        setState(() {
          _error = null;
          _step = _Step.choose;
        });
      }
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(22, s.s3, 22, s.s8),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: PcdBackButton(onPressed: back),
            ),
            SizedBox(height: s.s6),
            const Center(
              child: BrandMark(PcdAssets.theCut, width: 200, label: 'The Cut'),
            ),
            SizedBox(height: s.s4),
            Text(
              'Welcome back.',
              textAlign: TextAlign.center,
              style: context.text.titleL.copyWith(fontSize: 22),
            ),
            SizedBox(height: s.s2),
            Text(
              widget.reason ??
                  'Sign in to track orders, keep your reservations and earn '
                      'points at every PCD restaurant.',
              textAlign: TextAlign.center,
              style: context.text.bodyM.copyWith(color: c.soft),
            ),
            SizedBox(height: s.s6),
            ...body,
            if (_error != null && _step == _Step.choose) ...[
              SizedBox(height: s.s4),
              InfoBanner(tone: Tone.error, message: _error!),
            ],
            SizedBox(height: s.s8),
            Text(
              'By continuing you agree to the Terms and Privacy Policy.',
              style: context.text.bodyS.copyWith(color: c.inkSubtle),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
