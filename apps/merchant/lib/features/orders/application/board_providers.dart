import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/orders/domain/board.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Today's orders for the current location, kept live via Realtime.
///
/// The first load brings items; Realtime rows (no joins) are merged in and
/// items are fetched once for orders we haven't seen yet.
final StreamProvider<List<Order>> boardOrdersProvider =
    StreamProvider.autoDispose<List<Order>>((ref) async* {
      final locationId = ref.watch(workplaceProvider)?.locationId;
      if (locationId == null) {
        yield const [];
        return;
      }
      final repo = ref.watch(merchantRepositoryProvider);
      final byId = <String, Order>{
        for (final o in (await repo.boardOrders(locationId)).orThrow) o.id: o,
      };
      yield byId.values.toList();

      final since = DateTime.now().subtract(const Duration(hours: 12));
      await for (final rows in repo.watchLocationOrders(locationId)) {
        for (final row in rows) {
          if (row.status == OrderStatus.pendingPayment) continue;
          final prev = byId[row.id];
          if (prev != null) {
            byId[row.id] = row.copyWith(orderItems: prev.orderItems);
          } else if (row.status.isActive || row.createdAt.isAfter(since)) {
            final items = await repo.orderItems(row.id);
            byId[row.id] = row.copyWith(
              orderItems: items.valueOrNull ?? const [],
            );
          }
        }
        yield byId.values.toList();
      }
    });

/// "Now", ticking every 20 s for countdowns.
final StreamProvider<DateTime> boardNowProvider =
    StreamProvider.autoDispose<DateTime>((ref) async* {
      final clock = ref.watch(clockProvider);
      yield clock();
      yield* Stream.periodic(const Duration(seconds: 20), (_) => clock());
    });

/// Pause / busy / prep defaults for the current location.
final FutureProvider<StoreState?> storeStateProvider =
    FutureProvider.autoDispose<StoreState?>((ref) async {
      final locationId = ref.watch(workplaceProvider)?.locationId;
      if (locationId == null) return null;
      return (await ref
              .watch(merchantRepositoryProvider)
              .storeState(locationId))
          .orThrow;
    });

/// Lanes for the board view.
final Provider<AsyncValue<Map<BoardLane, List<Order>>>> boardLanesProvider =
    Provider.autoDispose<AsyncValue<Map<BoardLane, List<Order>>>>((ref) {
      final now = ref.watch(boardNowProvider).value ?? DateTime.now();
      final lead = ref.watch(storeStateProvider).value?.defaultPrepMinutes;
      return ref
          .watch(boardOrdersProvider)
          .whenData(
            (orders) => Board.group(orders, now, leadMinutes: lead ?? 20),
          );
    });

/// New orders someone has looked at (stops the chime for them).
class Acknowledged extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void ack(String orderId) {
    if (state.contains(orderId)) return;
    state = {...state, orderId};
  }

  void ackAll(Iterable<String> ids) => state = {...state, ...ids};
}

final acknowledgedProvider = NotifierProvider<Acknowledged, Set<String>>(
  Acknowledged.new,
);

/// New orders (and curbside arrivals) nobody has acknowledged yet.
final Provider<List<Order>> unacknowledgedProvider =
    Provider.autoDispose<List<Order>>((ref) {
      final lanes = ref.watch(boardLanesProvider).value;
      if (lanes == null) return const [];
      final acked = ref.watch(acknowledgedProvider);
      return [
        for (final o in lanes[BoardLane.fresh]!)
          if (!acked.contains(o.id)) o,
        for (final o in lanes[BoardLane.ready]!)
          if (o.arrivedAt != null && !acked.contains('arrived:${o.id}')) o,
      ];
    });

/// Order open in the detail panel.
class SelectedOrder extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? id) {
    state = id;
    if (id != null) {
      ref.read(acknowledgedProvider.notifier).ackAll([id, 'arrived:$id']);
    }
  }
}

final selectedOrderIdProvider = NotifierProvider<SelectedOrder, String?>(
  SelectedOrder.new,
);

// ------------------------------------------------------------------ device

/// The repeating new-order sound. Swappable in tests.
abstract class Chime {
  Future<void> start({double volume});
  Future<void> stop();
}

class AudioChime implements Chime {
  AudioPlayer? _player;
  bool _playing = false;

  @override
  Future<void> start({double volume = 1}) async {
    if (_playing) return;
    _playing = true;
    final p = _player ??= AudioPlayer();
    await p.setReleaseMode(ReleaseMode.loop);
    await p.setVolume(volume);
    await p.play(AssetSource('sounds/new_order.wav'));
  }

  @override
  Future<void> stop() async {
    if (!_playing) return;
    _playing = false;
    await _player?.stop();
  }
}

final chimeProvider = Provider<Chime>((ref) {
  final chime = AudioChime();
  ref.onDispose(() => unawaited(chime.stop()));
  return chime;
});

/// Board device preferences (sound on/volume, keep screen awake).
class BoardPrefs {
  const new({this.sound = true, this.volume = 1, this.keepAwake = true});

  final bool sound;
  final double volume;
  final bool keepAwake;
}

class BoardPrefsNotifier extends Notifier<BoardPrefs> {
  static const _sound = 'board.sound';
  static const _volume = 'board.volume';
  static const _awake = 'board.awake';

  @override
  BoardPrefs build() {
    final p = ref.watch(prefsProvider);
    return BoardPrefs(
      sound: p.getBool(_sound) ?? true,
      volume: p.getDouble(_volume) ?? 1,
      keepAwake: p.getBool(_awake) ?? true,
    );
  }

  Future<void> update({bool? sound, double? volume, bool? keepAwake}) async {
    final p = ref.read(prefsProvider);
    state = BoardPrefs(
      sound: sound ?? state.sound,
      volume: volume ?? state.volume,
      keepAwake: keepAwake ?? state.keepAwake,
    );
    await p.setBool(_sound, state.sound);
    await p.setDouble(_volume, state.volume);
    await p.setBool(_awake, state.keepAwake);
  }
}

final boardPrefsProvider = NotifierProvider<BoardPrefsNotifier, BoardPrefs>(
  BoardPrefsNotifier.new,
);

/// Screen-awake switch. Swappable in tests (the plugin isn't there).
final wakelockProvider = Provider<Future<void> Function(bool on)>(
  (ref) =>
      (on) => WakelockPlus.toggle(enable: on),
);

// ----------------------------------------------------------------- actions

/// Board actions; returns a friendly error message or null on success.
class BoardActions {
  new(this._ref);

  final Ref _ref;

  MerchantRepository get _repo => _ref.read(merchantRepositoryProvider);

  Future<String?> act(
    Order o,
    MerchantAction action, {
    int? prepMinutes,
    String? reason,
    int? amountCents,
  }) async {
    final res = await _repo.act(
      o.id,
      action,
      prepMinutes: prepMinutes,
      reason: reason,
      amountCents: amountCents,
    );
    return res.failureOrNull?.message;
  }

  Future<String?> next(Order o, NextStep step, {int? prepMinutes}) =>
      act(o, switch (step) {
        NextStep.accept => MerchantAction.accept,
        NextStep.start => MerchantAction.start,
        NextStep.ready => MerchantAction.ready,
        NextStep.pickedUp => MerchantAction.handedOff,
        NextStep.handToDriver => MerchantAction.outForDelivery,
        NextStep.delivered => MerchantAction.delivered,
      }, prepMinutes: prepMinutes);

  /// Pause ordering for [minutes] (null = rest of day) or resume.
  Future<String?> pause(int? minutes, {DateTime? now}) async {
    final loc = _ref.read(workplaceProvider)?.locationId;
    if (loc == null) return 'Pick a location first.';
    final at = now ?? DateTime.now();
    final until = minutes == null
        ? DateTime(at.year, at.month, at.day + 1, 4)
        : at.add(Duration(minutes: minutes));
    final state = _ref.read(storeStateProvider).value;
    final res = await _repo.setStore(
      loc,
      override: 'paused',
      until: until,
      extraMinutes: state?.busyExtraMinutes ?? 0,
    );
    _ref.invalidate(storeStateProvider);
    return res.failureOrNull?.message;
  }

  Future<String?> resume() => _setStore(override: 'auto');

  /// Busy mode adds minutes to every quoted prep time (0 turns it off).
  Future<String?> busy(int extraMinutes) {
    final s = _ref.read(storeStateProvider).value;
    return _setStore(
      override: s?.override ?? 'auto',
      until: s?.pausedUntil,
      extra: extraMinutes,
    );
  }

  Future<String?> _setStore({
    required String override,
    DateTime? until,
    int? extra,
  }) async {
    final loc = _ref.read(workplaceProvider)?.locationId;
    if (loc == null) return 'Pick a location first.';
    final res = await _repo.setStore(
      loc,
      override: override,
      until: until,
      extraMinutes:
          extra ?? _ref.read(storeStateProvider).value?.busyExtraMinutes ?? 0,
    );
    _ref.invalidate(storeStateProvider);
    return res.failureOrNull?.message;
  }
}

final boardActionsProvider = Provider<BoardActions>(BoardActions.new);
