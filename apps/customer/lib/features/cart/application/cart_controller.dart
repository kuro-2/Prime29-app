import 'dart:async';
import 'dart:convert';

import 'package:customer/app/providers.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

part 'cart_controller.g.dart';

/// What happened when adding to the cart.
enum AddOutcome { added, otherRestaurant }

/// The one-restaurant cart (PRD §4.5): persisted locally and, when signed
/// in, synced to `carts` (debounced). Prices are estimates only.
@Riverpod(keepAlive: true)
class CartController extends _$CartController {
  static const _key = 'cart.v1';
  static const _uuid = Uuid();
  Timer? _sync;

  @override
  Cart? build() {
    ref
      ..onDispose(() => _sync?.cancel())
      ..listen(currentUserProvider, (prev, next) {
        if (prev == null && next != null) unawaited(_adoptServerCart());
      });
    final raw = ref.read(prefsProvider).getString(_key);
    if (raw == null) return null;
    try {
      final cart = Cart.fromJson((jsonDecode(raw) as Map).cast());
      return cart.isEmpty ? null : cart;
    } on Object {
      return null;
    }
  }

  String newLineId() => _uuid.v4();

  /// Adds a configured item. Returns [AddOutcome.otherRestaurant] (and
  /// changes nothing) when the cart belongs to another restaurant, unless
  /// [replace] is true.
  AddOutcome add({
    required String restaurantId,
    required String restaurantName,
    required String locationId,
    required FulfillmentMode mode,
    required CartLine line,
    bool replace = false,
  }) {
    final current = state;
    if (current != null &&
        current.restaurantId != restaurantId &&
        !current.isEmpty &&
        !replace) {
      return AddOutcome.otherRestaurant;
    }
    final base =
        (current == null || current.restaurantId != restaurantId || replace)
        ? Cart(
            restaurantId: restaurantId,
            restaurantName: restaurantName,
            locationId: locationId,
            mode: mode,
          )
        : current;
    _set(base.add(line));
    return AddOutcome.added;
  }

  void replaceLine(String lineId, CartLine line) =>
      _update((c) => c.replace(lineId, line));

  void setQuantity(String lineId, int quantity) =>
      _update((c) => c.setQuantity(lineId, quantity));

  /// Removes a line; returns its index so it can be restored (undo).
  int remove(String lineId) {
    final index = state?.lines.indexWhere((l) => l.lineId == lineId) ?? -1;
    _update((c) => c.remove(lineId));
    return index;
  }

  void restore(CartLine line, int index) {
    final c = state;
    if (c == null) return;
    _set(c.restore(line, index));
  }

  void setMode(FulfillmentMode mode) =>
      _update((c) => c.withFulfillment(mode: mode));

  void setTime(DateTime? when) => _update(
    (c) => when == null
        ? c.withFulfillment(asap: true)
        : c.withFulfillment(scheduledFor: when),
  );

  void setPromo(String? code) => _update(
    (c) => c.withPromo(
      code == null || code.trim().isEmpty ? null : code.trim().toUpperCase(),
    ),
  );

  void setReward(String? rewardId) => _update((c) => c.withReward(rewardId));

  void markUnavailable(Set<String> itemIds) =>
      _update((c) => c.markUnavailable(itemIds));

  void clear() => _set(null);

  void _update(Cart Function(Cart) change) {
    final c = state;
    if (c == null) return;
    _set(change(c));
  }

  void _set(Cart? cart) {
    final next = (cart == null || cart.isEmpty) ? null : cart;
    state = next;
    final prefs = ref.read(prefsProvider);
    unawaited(
      next == null
          ? prefs.remove(_key)
          : prefs.setString(_key, jsonEncode(next.toJson())),
    );
    _scheduleSync();
  }

  void _scheduleSync() {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    _sync?.cancel();
    _sync = Timer(const Duration(milliseconds: 800), () {
      final repo = ref.read(discoveryRepositoryProvider);
      final cart = state;
      unawaited(
        cart == null ? repo.clearCarts(user.id) : repo.saveCart(user.id, cart),
      );
    });
  }

  /// After sign-in: keep the local cart if there is one (and push it),
  /// otherwise restore the server cart.
  Future<void> _adoptServerCart() async {
    if (state != null) {
      _scheduleSync();
      return;
    }
    final server = await ref.read(discoveryRepositoryProvider).latestCart();
    final cart = server.valueOrNull;
    if (cart != null && state == null) _set(cart);
  }
}
