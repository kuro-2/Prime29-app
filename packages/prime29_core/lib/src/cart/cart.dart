import 'package:prime29_core/src/cart/item_config.dart';
import 'package:prime29_core/src/models/enums.dart';

/// One line in the cart. Prices are client estimates for display only.
class CartLine {
  const new({
    required this.lineId,
    required this.itemId,
    required this.name,
    required this.unitEstimateCents,
    required this.quantity,
    this.modifiers = const [],
    this.notes,
    this.imagePath,
    this.unavailable = false,
  });

  factory fromJson(Map<String, dynamic> j) => CartLine(
    lineId: j['line_id'] as String,
    itemId: j['item_id'] as String,
    name: j['name'] as String,
    unitEstimateCents: j['unit_estimate_cents'] as int,
    quantity: j['quantity'] as int,
    notes: j['notes'] as String?,
    imagePath: j['image_path'] as String?,
    modifiers: [
      for (final m in (j['modifiers'] as List? ?? const []))
        ChosenModifier.fromJson((m as Map).cast<String, dynamic>()),
    ],
  );

  final String lineId;
  final String itemId;
  final String name;
  final int unitEstimateCents;
  final int quantity;
  final List<ChosenModifier> modifiers;
  final String? notes;
  final String? imagePath;

  /// Set after a menu refresh when the item disappeared or sold out.
  final bool unavailable;

  int get lineEstimateCents => unitEstimateCents * quantity;

  /// "Large · Thin crust · Left half: Mushrooms"
  String? get modifierSummary =>
      modifiers.isEmpty ? null : modifiers.map((m) => m.label).join(' · ');

  /// Lines with the same item, modifiers and notes merge.
  String get mergeKey => [
    itemId,
    for (final m in modifiers) '${m.modifierId}:${m.placement.name}',
    notes ?? '',
  ].join('|');

  CartLine copyWith({int? quantity, bool? unavailable}) => CartLine(
    lineId: lineId,
    itemId: itemId,
    name: name,
    unitEstimateCents: unitEstimateCents,
    quantity: quantity ?? this.quantity,
    modifiers: modifiers,
    notes: notes,
    imagePath: imagePath,
    unavailable: unavailable ?? this.unavailable,
  );

  Map<String, dynamic> toJson() => {
    'line_id': lineId,
    'item_id': itemId,
    'name': name,
    'unit_estimate_cents': unitEstimateCents,
    'quantity': quantity,
    'notes': ?notes,
    'image_path': ?imagePath,
    'modifiers': [for (final m in modifiers) m.toJson()],
  };
}

/// One-restaurant cart (PRD §4.5).
class Cart {
  const new({
    required this.restaurantId,
    required this.restaurantName,
    required this.locationId,
    this.mode = FulfillmentMode.delivery,
    this.scheduledFor,
    this.lines = const [],
    this.promoCode,
    this.rewardId,
  });

  factory fromJson(Map<String, dynamic> j) => Cart(
    restaurantId: j['restaurant_id'] as String,
    restaurantName: j['restaurant_name'] as String,
    locationId: j['location_id'] as String,
    mode: FulfillmentMode.values.byName(
      (j['mode'] as String?) ?? FulfillmentMode.delivery.name,
    ),
    scheduledFor: j['scheduled_for'] == null
        ? null
        : DateTime.parse(j['scheduled_for'] as String),
    promoCode: j['promo_code'] as String?,
    rewardId: j['reward_id'] as String?,
    lines: [
      for (final l in (j['lines'] as List? ?? const []))
        CartLine.fromJson((l as Map).cast<String, dynamic>()),
    ],
  );

  final String restaurantId;
  final String restaurantName;
  final String locationId;
  final FulfillmentMode mode;
  final DateTime? scheduledFor;
  final List<CartLine> lines;
  final String? promoCode;
  final String? rewardId;

  bool get isEmpty => lines.isEmpty;

  int get itemCount => lines.fold(0, (n, l) => n + l.quantity);

  /// Estimated subtotal of available lines.
  int get subtotalEstimateCents => lines
      .where((l) => !l.unavailable)
      .fold(0, (sum, l) => sum + l.lineEstimateCents);

  /// Cents still needed to reach a minimum order (0 when met).
  int shortfallCents(int minOrderCents) {
    final gap = minOrderCents - subtotalEstimateCents;
    return gap > 0 ? gap : 0;
  }

  /// 0–1 progress towards a minimum order.
  double minOrderProgress(int minOrderCents) => minOrderCents <= 0
      ? 1
      : (subtotalEstimateCents / minOrderCents).clamp(0, 1).toDouble();

  /// Adds a line, merging with an identical one.
  Cart add(CartLine line) {
    final i = lines.indexWhere((l) => l.mergeKey == line.mergeKey);
    if (i == -1) return _with(lines: [...lines, line]);
    final merged = lines[i].copyWith(
      quantity: lines[i].quantity + line.quantity,
    );
    return _with(lines: [...lines]..[i] = merged);
  }

  /// Replaces a line (editing from the cart). Quantity 0 removes it.
  Cart replace(String lineId, CartLine line) => _with(
    lines: [
      for (final l in lines)
        if (l.lineId == lineId) ...[if (line.quantity > 0) line] else l,
    ],
  );

  Cart setQuantity(String lineId, int quantity) => _with(
    lines: [
      for (final l in lines)
        if (l.lineId != lineId)
          l
        else if (quantity > 0)
          l.copyWith(quantity: quantity),
    ],
  );

  Cart remove(String lineId) => _with(
    lines: [
      for (final l in lines)
        if (l.lineId != lineId) l,
    ],
  );

  /// Inserts a previously removed line back (undo).
  Cart restore(CartLine line, int index) =>
      _with(lines: [...lines]..insert(index.clamp(0, lines.length), line));

  Cart withFulfillment({
    FulfillmentMode? mode,
    DateTime? scheduledFor,
    bool asap = false,
  }) => Cart(
    restaurantId: restaurantId,
    restaurantName: restaurantName,
    locationId: locationId,
    mode: mode ?? this.mode,
    scheduledFor: asap ? null : (scheduledFor ?? this.scheduledFor),
    lines: lines,
    promoCode: promoCode,
    rewardId: rewardId,
  );

  Cart withPromo(String? code) => Cart(
    restaurantId: restaurantId,
    restaurantName: restaurantName,
    locationId: locationId,
    mode: mode,
    scheduledFor: scheduledFor,
    lines: lines,
    promoCode: code,
    rewardId: rewardId,
  );

  Cart withReward(String? id) => Cart(
    restaurantId: restaurantId,
    restaurantName: restaurantName,
    locationId: locationId,
    mode: mode,
    scheduledFor: scheduledFor,
    lines: lines,
    promoCode: promoCode,
    rewardId: id,
  );

  /// Marks lines whose items are no longer orderable.
  Cart markUnavailable(Set<String> unavailableItemIds) => _with(
    lines: [
      for (final l in lines)
        l.copyWith(unavailable: unavailableItemIds.contains(l.itemId)),
    ],
  );

  Cart _with({required List<CartLine> lines}) => Cart(
    restaurantId: restaurantId,
    restaurantName: restaurantName,
    locationId: locationId,
    mode: mode,
    scheduledFor: scheduledFor,
    lines: lines,
    promoCode: promoCode,
    rewardId: rewardId,
  );

  Map<String, dynamic> toJson() => {
    'restaurant_id': restaurantId,
    'restaurant_name': restaurantName,
    'location_id': locationId,
    'mode': mode.name,
    'scheduled_for': ?scheduledFor?.toUtc().toIso8601String(),
    'promo_code': ?promoCode,
    'reward_id': ?rewardId,
    'lines': [for (final l in lines) l.toJson()],
  };
}

/// Builds a [CartLine] from a configured item.
CartLine lineFromConfig(
  ItemConfig config, {
  required String lineId,
  required int quantity,
  String? notes,
}) => CartLine(
  lineId: lineId,
  itemId: config.item.id,
  name: config.item.name,
  imagePath: config.item.imagePath,
  unitEstimateCents: config.unitEstimateCents,
  quantity: quantity,
  notes: (notes == null || notes.trim().isEmpty) ? null : notes.trim(),
  modifiers: config.chosen,
);
