import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/icons/prime29_icons.dart';
import 'package:prime29_ui/src/motion/press_scale.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';
import 'package:prime29_ui/src/tokens/motion.dart';

/// One option in a [SegmentedSwitch].
class SegmentOption<T> {
  const new({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// Pill track (card fill, border) with a light sliding pill: Tables |
/// Events, Carry Out | Delivery | Gift Card. Slides over `base`.
class SegmentedSwitch<T> extends StatelessWidget {
  const new({
    required this.options,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final List<SegmentOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final r = context.radius;
    final motion = context.motion;
    final index = options.indexWhere((o) => o.value == value);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return Container(
      constraints: BoxConstraints(
        minHeight: context.space.segmentedHeight * textScale.clamp(1, 1.6),
      ),
      padding: EdgeInsets.all(context.space.s1),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: r.rFull,
        border: Border.all(color: c.lineStrong),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segment = constraints.maxWidth / options.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: context.reduceMotion
                    ? Duration.zero
                    : motion.base.duration,
                curve: motion.base.curve,
                left: segment * (index < 0 ? 0 : index),
                top: 0,
                bottom: 0,
                width: segment,
                child: Container(
                  decoration: BoxDecoration(
                    color: c.tomato,
                    borderRadius: r.rFull,
                  ),
                ),
              ),
              Row(
                children: [
                  for (final o in options)
                    Expanded(
                      child: Semantics(
                        selected: o.value == value,
                        button: true,
                        label: o.label,
                        excludeSemantics: true,
                        child: InkWell(
                          borderRadius: r.rFull,
                          onTap: () {
                            if (o.value == value) return;
                            Prime29Haptics.selection();
                            onChanged(o.value);
                          },
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: context.space.s2,
                              horizontal: context.space.s2,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (o.icon != null) ...[
                                  Icon(
                                    o.icon,
                                    size: 18,
                                    color: o.value == value
                                        ? c.onTomato
                                        : c.ink,
                                  ),
                                  SizedBox(width: context.space.s1),
                                ],
                                Flexible(
                                  child: Text(
                                    o.label,
                                    textAlign: TextAlign.center,
                                    style: context.text.label.copyWith(
                                      color: o.value == value
                                          ? c.onTomato
                                          : c.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Filter / choice chip. Selected = tomato tint with ink label.
class Prime29Chip extends StatelessWidget {
  const new({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
    super.key,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: PressScale(
        child: Material(
          color: selected ? c.tomato : Colors.transparent,
          shape: StadiumBorder(
            side: BorderSide(color: selected ? c.tomato : c.lineStrong),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () {
              Prime29Haptics.selection();
              onSelected(!selected);
            },
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: context.space.touchTarget - 8,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.space.s4 - 2,
                  vertical: context.space.s2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(
                        icon,
                        size: 18,
                        color: selected ? c.onTomato : c.ink,
                      ),
                      SizedBox(width: context.space.s1),
                    ],
                    Text(
                      label,
                      style: context.text.label.copyWith(
                        fontWeight: FontWeight.w500,
                        color: selected ? c.onTomato : c.ink,
                      ),
                    ),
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

/// "− 1 +" stepper, `rFull`, min 1 by default, light haptic on change.
class QuantityStepper extends StatelessWidget {
  const new({
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 99,
    this.itemName,
    super.key,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;

  /// Used for screen-reader labels ("Quantity of Pepperoni Pizza").
  final String? itemName;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final size = context.space.touchTarget;
    Widget button(IconData icon, String label, int? next) => Semantics(
      button: true,
      label: label,
      enabled: next != null,
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: next == null
            ? null
            : () {
                Prime29Haptics.light();
                onChanged(next);
              },
        child: SizedBox.square(
          dimension: size,
          child: Icon(
            icon,
            size: 20,
            color: next == null ? c.inkSubtle : c.ink,
          ),
        ),
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: context.radius.rFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(
            Prime29Icons.minus,
            'Decrease quantity',
            value > min ? value - 1 : null,
          ),
          Semantics(
            label: itemName == null ? 'Quantity' : 'Quantity of $itemName',
            value: '$value',
            liveRegion: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 28),
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: context.text.price,
              ),
            ),
          ),
          button(
            Prime29Icons.plus,
            'Increase quantity',
            value < max ? value + 1 : null,
          ),
        ],
      ),
    );
  }
}

/// Single-select modifier row with optional "+$1.50" trailing price.
class RadioRow extends StatelessWidget {
  const new({
    required this.label,
    required this.selected,
    required this.onTap,
    this.trailing,
    this.subtitle,
    this.enabled = true,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? trailing;
  final String? subtitle;
  final bool enabled;

  @override
  Widget build(BuildContext context) => _OptionRow(
    label: label,
    subtitle: subtitle,
    trailing: trailing,
    selected: selected,
    enabled: enabled,
    onTap: onTap,
    inMutuallyExclusiveGroup: true,
    control: _RadioDot(selected: selected, enabled: enabled),
  );
}

/// Multi-select modifier row with optional trailing price.
class CheckRow extends StatelessWidget {
  const new({
    required this.label,
    required this.selected,
    required this.onTap,
    this.trailing,
    this.subtitle,
    this.enabled = true,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? trailing;
  final String? subtitle;
  final bool enabled;

  @override
  Widget build(BuildContext context) => _OptionRow(
    label: label,
    subtitle: subtitle,
    trailing: trailing,
    selected: selected,
    enabled: enabled,
    onTap: onTap,
    inMutuallyExclusiveGroup: false,
    control: _CheckBox(selected: selected, enabled: enabled),
  );
}

class _OptionRow extends StatelessWidget {
  const new({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.control,
    required this.enabled,
    required this.inMutuallyExclusiveGroup,
    this.trailing,
    this.subtitle,
  });

  final String label;
  final String? subtitle;
  final String? trailing;
  final bool selected;
  final bool enabled;
  final bool inMutuallyExclusiveGroup;
  final VoidCallback onTap;
  final Widget control;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: inMutuallyExclusiveGroup,
      enabled: enabled,
      label: [label, ?subtitle, ?trailing].join(', '),
      excludeSemantics: true,
      child: InkWell(
        onTap: enabled
            ? () {
                Prime29Haptics.selection();
                onTap();
              }
            : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: context.space.touchTarget + 8),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: context.space.s2),
            child: Row(
              children: [
                control,
                SizedBox(width: context.space.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: context.text.bodyL.copyWith(
                          color: enabled ? c.ink : c.inkSubtle,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: context.text.bodyS.copyWith(color: c.inkMuted),
                        ),
                    ],
                  ),
                ),
                if (trailing != null)
                  Text(
                    trailing!,
                    style: context.text.price.copyWith(
                      color: enabled ? c.inkMuted : c.inkSubtle,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  const new({required this.selected, required this.enabled});

  final bool selected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final color = !enabled ? c.line : (selected ? c.tomato : c.lineStrong);
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
      alignment: Alignment.center,
      child: AnimatedScale(
        scale: selected ? 1 : 0,
        duration: context.motion.quick.duration,
        curve: context.motion.quick.curve,
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: c.tomato, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

class _CheckBox extends StatelessWidget {
  const new({required this.selected, required this.enabled});

  final bool selected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return AnimatedContainer(
      duration: context.motion.quick.duration,
      curve: context.motion.quick.curve,
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: selected ? c.tomato : Colors.transparent,
        borderRadius: BorderRadius.circular(context.radius.xs),
        border: Border.all(
          color: !enabled ? c.line : (selected ? c.tomato : c.lineStrong),
          width: 2,
        ),
      ),
      child: AnimatedScale(
        scale: selected ? 1 : 0,
        duration: context.motion.quick.duration,
        child: Icon(Prime29Icons.check, size: 16, color: c.onTomato),
      ),
    );
  }
}

/// Pizza topping placement.
enum Placement { whole, left, right }

/// Whole / Left half / Right half picker with pizza-half icons.
class PlacementPicker extends StatelessWidget {
  const new({required this.value, required this.onChanged, super.key});

  final Placement value;
  final ValueChanged<Placement> onChanged;

  static String labelOf(Placement p) => switch (p) {
    Placement.whole => 'Whole',
    Placement.left => 'Left half',
    Placement.right => 'Right half',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final p in Placement.values)
          Semantics(
            selected: p == value,
            button: true,
            label: labelOf(p),
            excludeSemantics: true,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                Prime29Haptics.selection();
                onChanged(p);
              },
              child: SizedBox.square(
                dimension: context.space.touchTarget,
                child: Center(
                  child: Transform.flip(
                    flipX: p == Placement.right,
                    child: Icon(
                      p == Placement.whole
                          ? Prime29Icons.placementWhole
                          : Prime29Icons.placementHalf,
                      size: 22,
                      color: p == value ? c.tomato : c.inkSubtle,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// One tip choice. `percentBps == null` means custom; `0` means none.
class TipOption {
  const new({required this.label, required this.amountLabel, this.percentBps});

  final String label;
  final String amountLabel;
  final int? percentBps;
}

/// Five equal chips with % and $ beneath (DESIGN.md §8.6).
class TipSelector extends StatelessWidget {
  const new({
    required this.options,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  final List<TipOption> options;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) SizedBox(width: context.space.s2),
          Expanded(
            child: Semantics(
              selected: i == selectedIndex,
              button: true,
              label: '${options[i].label} tip, ${options[i].amountLabel}',
              excludeSemantics: true,
              child: PressScale(
                child: Material(
                  color: i == selectedIndex ? c.tomato : Colors.transparent,
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: i == selectedIndex ? c.tomato : c.lineStrong,
                    ),
                  ),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () {
                      Prime29Haptics.selection();
                      onSelected(i);
                    },
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: context.space.s2),
                      child: Column(
                        children: [
                          Text(
                            options[i].label,
                            style: context.text.label.copyWith(
                              color: i == selectedIndex ? c.onTomato : c.ink,
                            ),
                          ),
                          Text(
                            options[i].amountLabel,
                            style: context.text.bodyS.copyWith(
                              fontSize: 10,
                              color: i == selectedIndex
                                  ? c.onTomato.withValues(alpha: 0.75)
                                  : c.inkMuted,
                              fontFeatures: context.text.price.fontFeatures,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// A selectable time slot ("Today", "7:30 PM").
class TimeSlot {
  const new({
    required this.dayLabel,
    required this.timeLabel,
    required this.value,
  });

  final String dayLabel;
  final String timeLabel;
  final DateTime value;
}

/// ASAP + days + 15-minute slots. Slots are generated by `prime29_core`.
class TimeSlotPicker extends StatefulWidget {
  const new({
    required this.slots,
    required this.selected,
    required this.onSelected,
    this.allowAsap = true,
    super.key,
  });

  final List<TimeSlot> slots;

  /// `null` = ASAP.
  final DateTime? selected;
  final ValueChanged<DateTime?> onSelected;
  final bool allowAsap;

  @override
  State<TimeSlotPicker> createState() => _TimeSlotPickerState();
}

class _TimeSlotPickerState extends State<TimeSlotPicker> {
  late String? _day = widget.selected == null
      ? null
      : widget.slots
            .where((s) => s.value == widget.selected)
            .map((s) => s.dayLabel)
            .firstOrNull;

  @override
  Widget build(BuildContext context) {
    final days = <String>{for (final s in widget.slots) s.dayLabel}.toList();
    final day = _day ?? (widget.allowAsap ? null : days.firstOrNull);
    final slots = widget.slots.where((s) => s.dayLabel == day).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: context.space.s2,
          runSpacing: context.space.s2,
          children: [
            if (widget.allowAsap)
              Prime29Chip(
                label: 'ASAP',
                selected: widget.selected == null,
                onSelected: (_) {
                  setState(() => _day = null);
                  widget.onSelected(null);
                },
              ),
            for (final d in days)
              Prime29Chip(
                label: d,
                selected: day == d && widget.selected != null || (_day == d),
                onSelected: (_) => setState(() => _day = d),
              ),
          ],
        ),
        if (day != null) ...[
          SizedBox(height: context.space.s4),
          Wrap(
            spacing: context.space.s2,
            runSpacing: context.space.s2,
            children: [
              for (final s in slots)
                Prime29Chip(
                  label: s.timeLabel,
                  selected: s.value == widget.selected,
                  onSelected: (_) => widget.onSelected(s.value),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Settings row with a label, optional help text and a switch.
class ToggleRow extends StatelessWidget {
  const new({
    required this.label,
    required this.value,
    required this.onChanged,
    this.help,
    super.key,
  });

  final String label;
  final String? help;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: context.space.touchTarget + 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: context.text.bodyL),
                  if (help != null)
                    Text(
                      help!,
                      style: context.text.bodyS.copyWith(
                        color: context.tokens.inkMuted,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(width: context.space.s3),
            Switch.adaptive(
              value: value,
              onChanged: onChanged == null
                  ? null
                  : (v) {
                      Prime29Haptics.selection();
                      onChanged!(v);
                    },
            ),
          ],
        ),
      ),
    );
  }
}
