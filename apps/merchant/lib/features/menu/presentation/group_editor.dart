import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/features/menu/application/menu_controller.dart';
import 'package:merchant/features/menu/domain/menu_csv.dart';
import 'package:merchant/features/menu/presentation/menu_screen.dart';
import 'package:merchant/features/menu/presentation/section_editors.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Shared option groups (sizes, toppings…) reused across items.
class GroupLibrary extends ConsumerStatefulWidget {
  const new({required this.canEdit, super.key});

  final bool canEdit;

  @override
  ConsumerState<GroupLibrary> createState() => _GroupLibraryState();
}

class _GroupLibraryState extends ConsumerState<GroupLibrary> {
  String? _selected;

  Future<void> _add() async {
    final name = await promptText(
      context,
      title: 'New option group',
      label: 'Name',
    );
    if (name == null) return;
    final r = await ref.read(menuControllerProvider).save('modifier_groups', {
      'name': name,
    });
    if (!mounted) return;
    reportError(context, r.error);
    if (r.id != null) setState(() => _selected = r.id);
  }

  @override
  Widget build(BuildContext context) {
    final groups = ref.watch(modifierGroupsProvider);
    final s = context.space;
    return switch (groups) {
      AsyncData(:final value) => LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 900;
          final selected = value.where((g) => g.id == _selected).firstOrNull;
          final list = Column(
            children: [
              Expanded(
                child: value.isEmpty
                    ? const EmptyState(
                        icon: Prime29Icons.menu,
                        title: 'No option groups yet',
                        message:
                            'Make groups like Size or Toppings once and '
                            'reuse them on many items.',
                      )
                    : ListView(
                        children: [
                          for (final g in value)
                            ListTile(
                              selected: g.id == _selected,
                              title: Text(g.name),
                              subtitle: Text(
                                '${g.modifiers.length} options · '
                                '${g.required ? 'Required' : 'Optional'}',
                              ),
                              trailing: const Icon(Prime29Icons.chevronRight),
                              onTap: () {
                                setState(() => _selected = g.id);
                                if (!wide) {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => Scaffold(
                                        appBar: AppBar(title: Text(g.name)),
                                        body: GroupEditor(
                                          group: g,
                                          canEdit: widget.canEdit,
                                        ),
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                        ],
                      ),
              ),
              if (widget.canEdit)
                Padding(
                  padding: EdgeInsets.all(s.s3),
                  child: SecondaryButton(
                    label: 'Add option group',
                    icon: Prime29Icons.plus,
                    onPressed: () => unawaited(_add()),
                  ),
                ),
            ],
          );
          if (!wide) return list;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 380, child: list),
              VerticalDivider(width: 1, color: context.tokens.line),
              Expanded(
                child: selected == null
                    ? const EmptyState(
                        icon: Prime29Icons.edit,
                        title: 'Pick a group',
                        message: 'Choose an option group to edit it.',
                      )
                    : GroupEditor(
                        key: ValueKey(selected.id),
                        group: selected,
                        canEdit: widget.canEdit,
                      ),
              ),
            ],
          );
        },
      ),
      AsyncError() => EmptyState(
        icon: Prime29Icons.warning,
        title: "We couldn't load option groups",
        message: 'Check the connection and try again.',
        actionLabel: 'Try again',
        onAction: () => ref.invalidate(modifierGroupsProvider),
      ),
      _ => const Center(child: CircularProgressIndicator.adaptive()),
    };
  }
}

class _Row {
  new({this.id, String name = '', int priceCents = 0, this.isDefault = false})
    : name = TextEditingController(text: name),
      price = TextEditingController(
        text: priceCents == 0 ? '' : centsText(priceCents),
      );

  final String? id;
  final TextEditingController name;
  final TextEditingController price;
  bool isDefault;

  void dispose() {
    name.dispose();
    price.dispose();
  }
}

/// Group rules + its options. Validates min/max against the selection type.
class GroupEditor extends ConsumerStatefulWidget {
  const new({required this.group, required this.canEdit, super.key});

  final ModifierGroup group;
  final bool canEdit;

  @override
  ConsumerState<GroupEditor> createState() => _GroupEditorState();
}

class _GroupEditorState extends ConsumerState<GroupEditor> {
  ModifierGroup get g => widget.group;

  late final _name = TextEditingController(text: g.name);
  late ModifierSelection _selection = g.selection;
  late bool _required = g.required;
  late bool _placement = g.allowPlacement;
  late int _min = g.minSelect;
  late int? _max = g.maxSelect;
  late final List<_Row> _rows = [
    for (final m in g.modifiers)
      _Row(
        id: m.id,
        name: m.name,
        priceCents: m.priceCents,
        isDefault: m.isDefault,
      ),
  ];
  final _removed = <String>[];
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final min = _required ? (_min < 1 ? 1 : _min) : 0;
    final max = _selection == ModifierSelection.single ? 1 : _max;
    if (max != null && max < min) {
      reportError(context, 'The most a guest can pick must be at least $min.');
      return;
    }
    final named = _rows.where((r) => r.name.text.trim().isNotEmpty).toList();
    for (final r in named) {
      if (r.price.text.trim().isNotEmpty &&
          parsePriceCents(r.price.text) == null) {
        reportError(context, 'Check the price for "${r.name.text.trim()}".');
        return;
      }
    }
    setState(() => _saving = true);
    final ctl = ref.read(menuControllerProvider);
    var err = (await ctl.save('modifier_groups', {
      'id': g.id,
      'name': _name.text.trim(),
      'selection': _selection.name,
      'required': _required,
      'min_select': min,
      'max_select': max,
      'allow_placement': _placement,
    })).error;
    for (final id in _removed) {
      err ??= await ctl.delete('modifiers', id);
    }
    for (final (i, r) in named.indexed) {
      err ??= (await ctl.save('modifiers', {
        'id': ?r.id,
        'group_id': g.id,
        'name': r.name.text.trim(),
        'price_cents': parsePriceCents(r.price.text) ?? 0,
        'is_default': r.isDefault,
        'position': i,
      })).error;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    reportError(context, err, ok: 'Options saved');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final t = context.text;
    final edit = widget.canEdit;
    final now = DateTime.now();
    return EditorFrame(
      onSave: edit ? _save : null,
      saving: _saving,
      children: [
        Prime29TextField(label: 'Group name', controller: _name, enabled: edit),
        SizedBox(height: s.s3),
        SegmentedSwitch<ModifierSelection>(
          value: _selection,
          onChanged: (v) {
            if (edit) setState(() => _selection = v);
          },
          options: const [
            SegmentOption(value: ModifierSelection.single, label: 'Pick one'),
            SegmentOption(
              value: ModifierSelection.multi,
              label: 'Pick several',
            ),
          ],
        ),
        ToggleRow(
          label: 'Required',
          value: _required,
          onChanged: edit ? (v) => setState(() => _required = v) : null,
        ),
        if (_selection == ModifierSelection.multi) ...[
          Row(
            children: [
              Expanded(child: Text('At most', style: t.bodyL)),
              QuantityStepper(
                value: _max ?? 0,
                min: 0,
                onChanged: (v) {
                  if (edit) setState(() => _max = v == 0 ? null : v);
                },
              ),
            ],
          ),
          Text(
            _max == null ? 'No limit' : 'Guests can pick up to $_max.',
            style: t.bodyS.copyWith(color: context.tokens.inkMuted),
          ),
          if (_required)
            Row(
              children: [
                Expanded(child: Text('At least', style: t.bodyL)),
                QuantityStepper(
                  value: _min < 1 ? 1 : _min,
                  onChanged: (v) {
                    if (edit) setState(() => _min = v);
                  },
                ),
              ],
            ),
          ToggleRow(
            label: 'Half-and-half placement',
            help: 'For pizza toppings: whole, left or right half.',
            value: _placement,
            onChanged: edit ? (v) => setState(() => _placement = v) : null,
          ),
        ],
        const SectionHeader(title: 'Options'),
        for (final (i, r) in _rows.indexed)
          Padding(
            padding: EdgeInsets.only(bottom: s.s2),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Prime29TextField(
                    label: 'Option',
                    controller: r.name,
                    enabled: edit,
                  ),
                ),
                SizedBox(width: s.s2),
                Expanded(
                  flex: 2,
                  child: Prime29TextField(
                    label: '+ Price',
                    prefix: const Text(r'$'),
                    controller: r.price,
                    enabled: edit,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                ),
                Tooltip(
                  message: 'Selected by default',
                  child: Checkbox.adaptive(
                    value: r.isDefault,
                    onChanged: edit
                        ? (v) => setState(() => r.isDefault = v ?? false)
                        : null,
                  ),
                ),
                if (r.id != null)
                  _SoldOutSwitch(
                    soldOut:
                        g.modifiers
                            .firstWhere((m) => m.id == r.id)
                            .soldOutUntil
                            ?.isAfter(now) ??
                        false,
                    modifierId: r.id!,
                  ),
                if (edit)
                  Prime29IconButton(
                    icon: Prime29Icons.delete,
                    semanticLabel: 'Remove option',
                    onPressed: () => setState(() {
                      final removed = _rows.removeAt(i);
                      if (removed.id != null) _removed.add(removed.id!);
                    }),
                  ),
              ],
            ),
          ),
        if (edit) ...[
          SecondaryButton(
            label: 'Add option',
            icon: Prime29Icons.plus,
            onPressed: () => setState(() => _rows.add(_Row())),
          ),
          SizedBox(height: s.s5),
          DestructiveButton(
            label: 'Delete group',
            onPressed: () async {
              if (!await confirmDelete(
                context,
                'Delete "${g.name}"?',
                'It is removed from every item that uses it.',
              )) {
                return;
              }
              final err = await ref
                  .read(menuControllerProvider)
                  .delete('modifier_groups', g.id);
              if (context.mounted) reportError(context, err);
            },
          ),
        ],
      ],
    );
  }
}

/// Staff can 86 an option ("out of mushrooms").
class _SoldOutSwitch extends ConsumerWidget {
  const new({required this.soldOut, required this.modifierId});

  final bool soldOut;
  final String modifierId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Tooltip(
    message: soldOut ? 'Sold out' : 'Available',
    child: Switch.adaptive(
      value: !soldOut,
      onChanged: (available) async {
        SoldOutFor? d;
        if (!available) {
          d = await pickSoldOut(context);
          if (d == null) return;
        }
        final err = await ref
            .read(menuControllerProvider)
            .setModifierSoldOut(modifierId, d);
        if (context.mounted) reportError(context, err);
      },
    ),
  );
}
