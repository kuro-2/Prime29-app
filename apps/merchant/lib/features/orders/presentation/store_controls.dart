import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/features/orders/application/board_providers.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Store status pill in the top bar: Open / Busy +10 / Paused, which opens
/// pause and busy-mode controls (PRD §5.3). Staff may use it.
class StoreStatusButton extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(storeStateProvider).value;
    final now = ref.watch(boardNowProvider).value ?? DateTime.now();
    if (state == null) return const SizedBox.shrink();
    final c = context.tokens;
    final paused = state.pausedAt(now);
    final (label, icon, color, tint) = paused
        ? (
            state.pausedUntil == null || state.override == 'closed'
                ? 'Paused'
                : 'Paused until ${UsFormat.time(state.pausedUntil!)}',
            Prime29Icons.pause,
            c.chili,
            c.chiliTint,
          )
        : state.busyExtraMinutes > 0
        ? (
            'Busy +${state.busyExtraMinutes}',
            Prime29Icons.timer,
            c.saffron,
            c.saffronTint,
          )
        : ('Open', Prime29Icons.checkCircle, c.basil, c.basilTint);
    return Semantics(
      button: true,
      label: 'Store status: $label. Change',
      child: InkWell(
        borderRadius: context.radius.rFull,
        onTap: () => unawaited(_open(context, ref, state, paused)),
        child: StatusPill(label: label, icon: icon, color: color, tint: tint),
      ),
    );
  }

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    StoreState state,
    bool paused,
  ) async {
    final actions = ref.read(boardActionsProvider);
    final messenger = ScaffoldMessenger.of(context);
    Future<void> run(Future<String?> f) async {
      final err = await f;
      if (err != null) messenger.showSnackBar(SnackBar(content: Text(err)));
    }

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) {
        final s = context.space;
        void done(Future<String?> f) {
          Navigator.pop(sheet);
          unawaited(run(f));
        }

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(s.s5, 0, s.s5, s.s5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Store status', style: context.text.titleL),
                SizedBox(height: s.s4),
                if (paused)
                  PrimaryButton(
                    label: 'Resume taking orders',
                    onPressed: () => done(actions.resume()),
                  )
                else ...[
                  Text('Pause new orders', style: context.text.label),
                  SizedBox(height: s.s2),
                  Wrap(
                    spacing: s.s2,
                    runSpacing: s.s2,
                    children: [
                      for (final m in const [15, 30, 60])
                        Prime29Chip(
                          label: '$m min',
                          selected: false,
                          onSelected: (_) => done(actions.pause(m)),
                        ),
                      Prime29Chip(
                        label: 'Rest of day',
                        selected: false,
                        onSelected: (_) => done(actions.pause(null)),
                      ),
                    ],
                  ),
                ],
                SizedBox(height: s.s5),
                Text(
                  'Busy mode (adds to prep times)',
                  style: context.text.label,
                ),
                SizedBox(height: s.s2),
                Wrap(
                  spacing: s.s2,
                  runSpacing: s.s2,
                  children: [
                    for (final m in const [0, 10, 20])
                      Prime29Chip(
                        label: m == 0 ? 'Off' : '+$m min',
                        selected: state.busyExtraMinutes == m,
                        onSelected: (_) => done(actions.busy(m)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
