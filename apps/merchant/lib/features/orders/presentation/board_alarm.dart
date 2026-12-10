import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/features/orders/application/board_providers.dart';
import 'package:merchant/features/orders/domain/board.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Wraps the signed-in shell: chimes on repeat while any new order (or
/// curbside arrival) is unacknowledged, keeps the screen awake, and shows
/// a banner when the board isn't on screen (DESIGN §9.1).
class BoardAlarm extends ConsumerStatefulWidget {
  const new({
    required this.child,
    required this.onBoard,
    required this.onView,
    super.key,
  });

  final Widget child;

  /// Whether the orders board is the visible tab.
  final bool onBoard;

  /// Go to the board and open this order.
  final ValueChanged<String> onView;

  @override
  ConsumerState<BoardAlarm> createState() => _BoardAlarmState();
}

class _BoardAlarmState extends ConsumerState<BoardAlarm> {
  // Kept so dispose() never touches ref (unsafe once unmounting).
  late final Chime _chime;
  late final Future<void> Function(bool) _wakelock;

  @override
  void initState() {
    super.initState();
    _chime = ref.read(chimeProvider);
    _wakelock = ref.read(wakelockProvider);
    final prefs = ref.read(boardPrefsProvider);
    unawaited(_wake(prefs.keepAwake));
  }

  @override
  void dispose() {
    unawaited(_wake(false));
    unawaited(_chime.stop());
    super.dispose();
  }

  Future<void> _wake(bool on) async {
    try {
      await _wakelock(on);
    } on Object {
      // Not supported on this platform (e.g. some browsers); harmless.
    }
  }

  Future<void> _sync(List<Order> pending, BoardPrefs prefs) async {
    final chime = _chime;
    try {
      if (pending.isNotEmpty && prefs.sound) {
        await chime.start(volume: prefs.volume);
      } else {
        await chime.stop();
      }
    } on Object {
      // Browsers block audio until the first tap; the banner still shows.
    }
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(unacknowledgedProvider, (_, next) {
        unawaited(_sync(next, ref.read(boardPrefsProvider)));
      })
      ..listen(boardPrefsProvider, (prev, next) {
        if (prev?.keepAwake != next.keepAwake) unawaited(_wake(next.keepAwake));
        unawaited(_sync(ref.read(unacknowledgedProvider), next));
      });
    final pending = ref.watch(unacknowledgedProvider);
    final first = pending.firstOrNull;
    return Stack(
      children: [
        widget.child,
        if (first != null && !widget.onBoard)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.all(context.space.s3),
                child: NewOrderAlertOverlay(
                  message: _message(first, pending.length),
                  onView: () => widget.onView(first.id),
                ),
              ),
            ),
          ),
      ],
    );
  }

  static String _message(Order o, int count) {
    final more = count > 1 ? ' (+${count - 1} more)' : '';
    if (o.arrivedAt != null && o.status != OrderStatus.placed) {
      return 'Guest is here for #${o.shortCode}$more — View';
    }
    return 'New order #${o.shortCode} · ${Board.modeLabel(o.mode)} · '
        '${Money(o.totalCents).format()}$more — View';
  }
}
