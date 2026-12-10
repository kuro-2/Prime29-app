import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/session.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// "Switch user" on a shared tablet: enter a 4-digit staff PIN.
Future<void> showPinSwitch(BuildContext context, WidgetRef ref) async {
  final place = ref.read(workplaceProvider);
  if (place == null) return;
  final messenger = ScaffoldMessenger.of(context);
  final pin = await showPinPad(
    context,
    title: 'Enter your PIN',
    footer: ref.read(actingAsProvider) == null
        ? null
        : TextButton(
            onPressed: () {
              ref.read(actingAsProvider.notifier).set(null);
              Navigator.pop(context);
            },
            child: const Text('Back to the signed-in account'),
          ),
  );
  if (pin == null) return;
  final res = await ref
      .read(merchantRepositoryProvider)
      .checkPin(place.restaurantId, pin);
  final who = res.valueOrNull;
  if (who == null) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(res.failureOrNull?.message ?? "That PIN doesn't match."),
      ),
    );
    return;
  }
  ref.read(actingAsProvider.notifier).set((name: who.name, role: who.role));
  messenger.showSnackBar(SnackBar(content: Text('Hi ${who.name}')));
}

/// Set your own PIN for this restaurant.
Future<void> showSetPin(BuildContext context, WidgetRef ref) async {
  final place = ref.read(workplaceProvider);
  if (place == null) return;
  final messenger = ScaffoldMessenger.of(context);
  final pin = await showPinPad(context, title: 'Choose a 4-digit PIN');
  if (pin == null) return;
  final res = await ref
      .read(merchantRepositoryProvider)
      .setPin(place.restaurantId, pin);
  messenger.showSnackBar(
    SnackBar(content: Text(res.failureOrNull?.message ?? 'PIN saved')),
  );
}

/// Returns the 4 digits entered, or null when dismissed.
Future<String?> showPinPad(
  BuildContext context, {
  required String title,
  Widget? footer,
}) => showDialog<String>(
  context: context,
  builder: (_) => _PinPad(title: title, footer: footer),
);

class _PinPad extends StatefulWidget {
  const new({required this.title, this.footer});

  final String title;
  final Widget? footer;

  @override
  State<_PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<_PinPad> {
  String _digits = '';

  void _tap(String d) {
    if (_digits.length >= 4) return;
    setState(() => _digits += d);
    if (_digits.length == 4) {
      final pin = _digits;
      unawaited(
        Future<void>.delayed(Prime29Motion.standard.quick.duration, () {
          if (mounted) Navigator.pop(context, pin);
        }),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final c = context.tokens;
    Widget key(String label, {VoidCallback? onTap, IconData? icon}) => Padding(
      padding: EdgeInsets.all(s.s1),
      child: SizedBox.square(
        dimension: s.merchantAction,
        child: OutlinedButton(
          onPressed: onTap ?? () => _tap(label),
          style: OutlinedButton.styleFrom(shape: const CircleBorder()),
          child: icon != null
              ? Icon(icon, semanticLabel: label)
              : Text(label, style: context.text.titleL),
        ),
      ),
    );
    return AlertDialog(
      title: Text(widget.title, textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            label: '${_digits.length} of 4 digits entered',
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 4; i++)
                  Container(
                    margin: EdgeInsets.all(s.s2),
                    width: s.s3,
                    height: s.s3,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < _digits.length ? c.ink : c.line,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: s.s3),
          for (final row in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ])
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [for (final d in row) key(d)],
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(dimension: s.merchantAction + s.s2),
              key('0'),
              key(
                'Delete',
                icon: Prime29Icons.clear,
                onTap: _digits.isEmpty
                    ? null
                    : () => setState(
                        () =>
                            _digits = _digits.substring(0, _digits.length - 1),
                      ),
              ),
            ],
          ),
          ?widget.footer,
        ],
      ),
    );
  }
}
