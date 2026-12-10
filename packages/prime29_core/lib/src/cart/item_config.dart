import 'package:prime29_core/src/models/enums.dart';
import 'package:prime29_core/src/models/menu.dart';

/// Where a topping goes on a pizza.
enum ToppingPlacement {
  whole,
  left,
  right;

  String get label => switch (this) {
    whole => 'Whole',
    left => 'Left half',
    right => 'Right half',
  };
}

/// One chosen modifier.
class Selection {
  const new(this.modifierId, {this.placement = ToppingPlacement.whole});

  final String modifierId;
  final ToppingPlacement placement;
}

/// Why a modifier group is not satisfied yet.
class GroupIssue {
  const new(this.groupId, this.message);

  final String groupId;

  /// "Choose 1", "Choose at least 2", "Choose up to 3".
  final String message;
}

/// Pure item configuration: defaults, validation, price estimate, summary.
///
/// Estimates only: `quote_order` is the authority. Pricing rules mirrored
/// from the server: the first `free_quantity` picks of a group are free; a
/// half-pizza topping costs the same as a whole one.
class ItemConfig {
  new(this.item, Map<String, List<Selection>> selections)
    : selections = {
        for (final e in selections.entries) e.key: List.unmodifiable(e.value),
      };

  /// Starts with each group's defaults selected.
  factory withDefaults(MenuItem item, {DateTime? now}) {
    final at = now ?? DateTime.now();
    return ItemConfig(item, {
      for (final g in item.modifierGroups)
        g.id: [
          for (final m in g.modifiers)
            if (m.isDefault && !_soldOut(m, at)) Selection(m.id),
        ],
    });
  }

  final MenuItem item;
  final Map<String, List<Selection>> selections;

  static bool _soldOut(Modifier m, DateTime now) =>
      !m.active || (m.soldOutUntil != null && m.soldOutUntil!.isAfter(now));

  List<Selection> selectedIn(String groupId) => selections[groupId] ?? const [];

  bool isSelected(String groupId, String modifierId) =>
      selectedIn(groupId).any((s) => s.modifierId == modifierId);

  ToppingPlacement? placementOf(String groupId, String modifierId) {
    for (final s in selectedIn(groupId)) {
      if (s.modifierId == modifierId) return s.placement;
    }
    return null;
  }

  /// Tapping an option: single groups replace, multi groups toggle (and
  /// refuse to exceed max).
  ItemConfig toggle(
    ModifierGroup group,
    String modifierId, {
    ToppingPlacement placement = ToppingPlacement.whole,
  }) {
    final current = selectedIn(group.id);
    final List<Selection> next;
    if (group.selection == ModifierSelection.single) {
      next = isSelected(group.id, modifierId) && !group.required
          ? const []
          : [Selection(modifierId, placement: placement)];
    } else if (isSelected(group.id, modifierId)) {
      next = [
        for (final s in current)
          if (s.modifierId != modifierId) s,
      ];
    } else {
      final max = group.maxSelect;
      if (max != null && current.length >= max) return this;
      next = [...current, Selection(modifierId, placement: placement)];
    }
    return ItemConfig(item, {...selections, group.id: next});
  }

  ItemConfig setPlacement(
    String groupId,
    String modifierId,
    ToppingPlacement placement,
  ) => ItemConfig(item, {
    ...selections,
    groupId: [
      for (final s in selectedIn(groupId))
        if (s.modifierId == modifierId)
          Selection(modifierId, placement: placement)
        else
          s,
    ],
  });

  /// Unmet groups, in display order.
  List<GroupIssue> get issues {
    final out = <GroupIssue>[];
    for (final g in item.modifierGroups) {
      final n = selectedIn(g.id).length;
      final min = g.required
          ? (g.minSelect < 1 ? 1 : g.minSelect)
          : g.minSelect;
      final max = g.selection == ModifierSelection.single ? 1 : g.maxSelect;
      if (n < min) {
        out.add(
          GroupIssue(
            g.id,
            g.selection == ModifierSelection.single || min == 1
                ? 'Choose $min'
                : 'Choose at least $min',
          ),
        );
      } else if (max != null && n > max) {
        out.add(GroupIssue(g.id, 'Choose up to $max'));
      }
    }
    return out;
  }

  bool get isValid => issues.isEmpty;

  /// "Required · Choose 1" / "Optional · Choose up to 10".
  static String helperFor(ModifierGroup g) {
    final max = g.selection == ModifierSelection.single ? 1 : g.maxSelect;
    final min = g.required ? (g.minSelect < 1 ? 1 : g.minSelect) : g.minSelect;
    final prefix = g.required || min > 0 ? 'Required' : 'Optional';
    final rule = switch ((min, max)) {
      (final a, final b) when b != null && a == b => 'Choose $a',
      (final a, final b) when a > 0 && b != null => 'Choose $a–$b',
      (final a, null) when a > 0 => 'Choose at least $a',
      (_, final b?) => 'Choose up to $b',
      _ => 'Choose any',
    };
    final free = g.freeQuantity > 0 ? ' · First ${g.freeQuantity} free' : '';
    return '$prefix · $rule$free';
  }

  /// Price of each chosen modifier after free-quantity rules.
  Map<String, int> chargedPrices() {
    final out = <String, int>{};
    for (final g in item.modifierGroups) {
      var free = g.freeQuantity;
      for (final s in selectedIn(g.id)) {
        final m = _modifier(g, s.modifierId);
        if (m == null) continue;
        if (free > 0) {
          free--;
          out[m.id] = 0;
        } else {
          out[m.id] = m.priceCents;
        }
      }
    }
    return out;
  }

  /// Unit estimate in cents (base or location price + modifiers).
  int get unitEstimateCents =>
      item.priceCents + chargedPrices().values.fold(0, (a, b) => a + b);

  int estimateFor(int quantity) => unitEstimateCents * quantity;

  /// Chosen modifiers in display order, for the cart line.
  List<ChosenModifier> get chosen {
    final prices = chargedPrices();
    return [
      for (final g in item.modifierGroups)
        for (final s in selectedIn(g.id))
          if (_modifier(g, s.modifierId) case final m?)
            ChosenModifier(
              groupId: g.id,
              groupName: g.name,
              modifierId: m.id,
              name: m.name,
              priceCents: prices[m.id] ?? m.priceCents,
              placement: g.allowPlacement
                  ? s.placement
                  : ToppingPlacement.whole,
            ),
    ];
  }

  static Modifier? _modifier(ModifierGroup g, String id) {
    for (final m in g.modifiers) {
      if (m.id == id) return m;
    }
    return null;
  }
}

/// A modifier as stored on a cart line (snapshot for display).
class ChosenModifier {
  const new({
    required this.groupId,
    required this.groupName,
    required this.modifierId,
    required this.name,
    required this.priceCents,
    this.placement = ToppingPlacement.whole,
  });

  factory fromJson(Map<String, dynamic> j) => ChosenModifier(
    groupId: j['group_id'] as String,
    groupName: j['group_name'] as String,
    modifierId: j['modifier_id'] as String,
    name: j['name'] as String,
    priceCents: j['price_cents'] as int,
    placement: ToppingPlacement.values.byName(
      (j['placement'] as String?) ?? ToppingPlacement.whole.name,
    ),
  );

  final String groupId;
  final String groupName;
  final String modifierId;
  final String name;
  final int priceCents;
  final ToppingPlacement placement;

  Map<String, dynamic> toJson() => {
    'group_id': groupId,
    'group_name': groupName,
    'modifier_id': modifierId,
    'name': name,
    'price_cents': priceCents,
    'placement': placement.name,
  };

  String get label =>
      placement == ToppingPlacement.whole ? name : '${placement.label}: $name';
}
