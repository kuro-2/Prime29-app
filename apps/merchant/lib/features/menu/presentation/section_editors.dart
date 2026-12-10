import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/menu/application/menu_controller.dart';
import 'package:merchant/features/menu/presentation/menu_screen.dart';
import 'package:merchant/features/onboarding/presentation/hours_editor.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Shows a controller error (if any) as a snackbar.
void reportError(BuildContext context, String? error, {String? ok}) {
  final text = error ?? ok;
  if (text == null || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

/// Editor scaffold: scrollable form + sticky save bar.
class EditorFrame extends StatelessWidget {
  const new({
    required this.children,
    this.onSave,
    this.saving = false,
    super.key,
  });

  final List<Widget> children;
  final VoidCallback? onSave;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return Column(
      children: [
        Expanded(
          child: ListView(padding: EdgeInsets.all(s.s5), children: children),
        ),
        if (onSave != null)
          StickyBottomBar(
            child: PrimaryButton(
              label: 'Save changes',
              loading: saving,
              onPressed: saving ? null : onSave,
            ),
          ),
      ],
    );
  }
}

/// Menu: name and availability schedule (no schedule = all day).
class MenuEditor extends ConsumerStatefulWidget {
  const new({required this.menu, super.key});

  final Menu menu;

  @override
  ConsumerState<MenuEditor> createState() => _MenuEditorState();
}

class _MenuEditorState extends ConsumerState<MenuEditor> {
  late final _name = TextEditingController(text: widget.menu.name);
  late bool _allDay = widget.menu.menuSchedules.isEmpty;
  late List<OpenRange> _ranges = widget.menu.menuSchedules.isEmpty
      ? defaultHours()
      : [
          for (final s in widget.menu.menuSchedules)
            (
              weekday: s.weekday,
              opens: s.starts.substring(0, 5),
              closes: s.ends.substring(0, 5),
            ),
        ];
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final ctl = ref.read(menuControllerProvider);
    final r = await ctl.save('menus', {
      'id': widget.menu.id,
      'name': _name.text.trim(),
    });
    final err =
        r.error ??
        await ctl.saveSchedules(widget.menu.id, [
          if (!_allDay)
            for (final x in _ranges)
              (weekday: x.weekday, starts: x.opens, ends: x.closes),
        ]);
    if (!mounted) return;
    setState(() => _saving = false);
    reportError(context, err, ok: 'Menu saved');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final manager = canManage(ref.watch(effectiveRoleProvider));
    return EditorFrame(
      onSave: manager ? _save : null,
      saving: _saving,
      children: [
        Prime29TextField(label: 'Menu name', controller: _name),
        SizedBox(height: s.s4),
        ToggleRow(
          label: 'Available all day',
          help: 'Turn off to set times, e.g. Breakfast 7–11 AM.',
          value: _allDay,
          onChanged: (v) => setState(() => _allDay = v),
        ),
        if (!_allDay)
          WeeklyHours(
            value: _ranges,
            onChanged: (v) => setState(() => _ranges = v),
          ),
        if (manager) ...[
          SizedBox(height: s.s5),
          SecondaryButton(
            label: 'Add category',
            icon: Prime29Icons.plus,
            onPressed: () async {
              final name = await promptText(
                context,
                title: 'New category',
                label: 'Name',
              );
              if (name == null) return;
              final r = await ref.read(menuControllerProvider).save(
                'categories',
                {
                  'menu_id': widget.menu.id,
                  'name': name,
                  'position': widget.menu.categories.length,
                },
              );
              if (!context.mounted) return;
              reportError(context, r.error);
              if (r.id != null) {
                ref
                    .read(selectedMenuNodeProvider.notifier)
                    .select('cat:${r.id}');
              }
            },
          ),
          SizedBox(height: s.s3),
          DestructiveButton(
            label: 'Delete menu',
            onPressed: () async {
              if (!await confirmDelete(
                context,
                'Delete "${widget.menu.name}"?',
                'Its categories are deleted too. Items stay in your library '
                    'without a category.',
              )) {
                return;
              }
              final err = await ref
                  .read(menuControllerProvider)
                  .delete('menus', widget.menu.id);
              ref.read(selectedMenuNodeProvider.notifier).select(null);
              if (context.mounted) reportError(context, err);
            },
          ),
        ],
      ],
    );
  }
}

/// Category: name, description, add items, bulk price change.
class CategoryEditor extends ConsumerStatefulWidget {
  const new({required this.menuId, required this.category, super.key});

  final String menuId;
  final MenuCategory category;

  @override
  ConsumerState<CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends ConsumerState<CategoryEditor> {
  late final _name = TextEditingController(text: widget.category.name);
  late final _description = TextEditingController(
    text: widget.category.description ?? '',
  );
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final r = await ref.read(menuControllerProvider).save('categories', {
      'id': widget.category.id,
      'name': _name.text.trim(),
      'description': _description.text.trim().isEmpty
          ? null
          : _description.text.trim(),
    });
    if (!mounted) return;
    setState(() => _saving = false);
    reportError(context, r.error, ok: 'Category saved');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final manager = canManage(ref.watch(effectiveRoleProvider));
    return EditorFrame(
      onSave: manager ? _save : null,
      saving: _saving,
      children: [
        Prime29TextField(label: 'Category name', controller: _name),
        SizedBox(height: s.s3),
        Prime29TextField(
          label: 'Description (optional)',
          controller: _description,
          maxLines: 2,
        ),
        if (manager) ...[
          SizedBox(height: s.s5),
          SecondaryButton(
            label: 'Add item',
            icon: Prime29Icons.plus,
            onPressed: () async {
              final name = await promptText(
                context,
                title: 'New item',
                label: 'Name',
              );
              if (name == null) return;
              final r = await ref.read(menuControllerProvider).save('items', {
                'category_id': widget.category.id,
                'name': name,
                'base_price_cents': 0,
                'position': widget.category.items.length,
              });
              if (!context.mounted) return;
              reportError(context, r.error);
              if (r.id != null) {
                ref
                    .read(selectedMenuNodeProvider.notifier)
                    .select('item:${r.id}');
              }
            },
          ),
          SizedBox(height: s.s3),
          SecondaryButton(
            label: 'Change prices',
            icon: Prime29Icons.percent,
            onPressed: widget.category.items.isEmpty
                ? null
                : () => unawaited(_bulk(context)),
          ),
          SizedBox(height: s.s3),
          DestructiveButton(
            label: 'Delete category',
            onPressed: () async {
              if (!await confirmDelete(
                context,
                'Delete "${widget.category.name}"?',
                'Items in it stay in your library without a category.',
              )) {
                return;
              }
              final err = await ref
                  .read(menuControllerProvider)
                  .delete('categories', widget.category.id);
              ref.read(selectedMenuNodeProvider.notifier).select(null);
              if (context.mounted) reportError(context, err);
            },
          ),
        ],
      ],
    );
  }

  /// Bulk edit: +/- percent or dollars across this category (PRD §5.4).
  Future<void> _bulk(BuildContext context) async {
    final amount = TextEditingController();
    var percent = true;
    final result = await showDialog<({bool percent, double value})>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text('Change ${widget.category.items.length} prices'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedSwitch<bool>(
                value: percent,
                onChanged: (v) => setDialog(() => percent = v),
                options: const [
                  SegmentOption(value: true, label: '%'),
                  SegmentOption(value: false, label: r'$'),
                ],
              ),
              SizedBox(height: context.space.s3),
              Prime29TextField(
                label: percent
                    ? 'Percent (e.g. 5 or -10)'
                    : 'Dollars (e.g. 0.50)',
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                final v = double.tryParse(amount.text.trim());
                if (v == null || v == 0) return;
                Navigator.pop(context, (percent: percent, value: v));
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
    amount.dispose();
    if (result == null) return;
    final err = await ref
        .read(menuControllerProvider)
        .bulkPrice(
          widget.category.items,
          percent: result.percent ? result.value : null,
          deltaCents: result.percent ? null : (result.value * 100).round(),
        );
    if (context.mounted) reportError(context, err, ok: 'Prices updated');
  }
}

Future<bool> confirmDelete(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog.adaptive(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    ) ??
    false;
