import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/integrations/application/toast_controller.dart';
import 'package:merchant/features/menu/application/menu_controller.dart';
import 'package:merchant/features/menu/domain/menu_csv.dart';
import 'package:merchant/features/menu/presentation/group_editor.dart';
import 'package:merchant/features/menu/presentation/item_editor.dart';
import 'package:merchant/features/menu/presentation/section_editors.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Selected node in the menu tree: `menu:<id>`, `cat:<id>`, `item:<id>`.
class SelectedMenuNode extends Notifier<String?> {
  @override
  String? build() => null;

  // Reads better at call sites than a setter: notifier.select(id).
  // ignore: use_setters_to_change_properties
  void select(String? id) => state = id;
}

final selectedMenuNodeProvider = NotifierProvider<SelectedMenuNode, String?>(
  SelectedMenuNode.new,
);

/// Menu manager (PRD §5.4, DESIGN §9.2). Changes publish instantly to the
/// customer app over Realtime, hence the "Live" pill.
class MenuScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const _Header(),
          const TabBar(
            tabs: [
              Tab(text: 'Menu'),
              Tab(text: 'Modifier groups'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                const _MenuTab(),
                GroupLibrary(
                  canEdit: canManage(ref.watch(effectiveRoleProvider)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final c = context.tokens;
    final manager = canManage(ref.watch(effectiveRoleProvider));
    final menus = ref.watch(merchantMenusProvider).value;
    // Names, prices and availability come from Toast for linked stores;
    // edits to them are refused by the database (guard_toast_menu).
    final toast = ref.watch(toastHealthProvider).value?.linked ?? false;
    return Padding(
      padding: EdgeInsets.fromLTRB(s.s4, s.s3, s.s4, s.s1),
      child: Row(
        children: [
          Text('Menu', style: context.text.titleL),
          SizedBox(width: s.s3),
          StatusPill(
            label: 'Live',
            icon: Prime29Icons.checkCircle,
            color: c.basil,
            tint: c.basilTint,
          ),
          if (toast) ...[
            SizedBox(width: s.s2),
            const PosSyncBadge(ok: true, label: 'Managed in Toast'),
          ],
          const Spacer(),
          if (manager && toast)
            QuietButton(
              label: 'Sync from Toast',
              onPressed: () async {
                final r = await ref.read(toastControllerProvider).syncMenu();
                ref.invalidate(merchantMenusProvider);
                if (context.mounted) {
                  showPrime29Snackbar(context, r.error ?? r.summary!);
                }
              },
            )
          else if (manager) ...[
            QuietButton(
              label: 'Import CSV',
              onPressed: () => unawaited(_import(context, ref)),
            ),
            QuietButton(
              label: 'Export CSV',
              onPressed: menus == null
                  ? null
                  : () => unawaited(_export(context, menus)),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv'],
    );
    final file = picked.singleOrNull;
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!context.mounted) return;
    final parsed = parseMenuCsv(utf8.decode(bytes, allowMalformed: true));
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog.adaptive(
        title: Text('Import ${parsed.rows.length} items?'),
        content: SingleChildScrollView(
          child: Text(
            [
              _importIntro,
              if (parsed.errors.isNotEmpty) ...[
                '',
                '${parsed.errors.length} rows will be skipped:',
                ...parsed.errors.take(8),
              ],
            ].join('\n'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: parsed.rows.isEmpty
                ? null
                : () => Navigator.pop(context, true),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    if (go != true) return;
    final r = await ref.read(menuControllerProvider).importCsv(parsed.rows);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          r.error ?? 'Imported: ${r.added} added, ${r.updated} updated.',
        ),
      ),
    );
  }

  Future<void> _export(BuildContext context, List<Menu> menus) async {
    final csv = exportMenuCsv(menus);
    final messenger = ScaffoldMessenger.of(context);
    final saved = await FilePicker.saveFile(
      fileName: 'menu.csv',
      mimeType: 'text/csv',
      bytes: Uint8List.fromList(utf8.encode(csv)),
    );
    if (saved == null) {
      // Some platforms can't save directly; copy instead.
      await Clipboard.setData(ClipboardData(text: csv));
      messenger.showSnackBar(
        const SnackBar(content: Text('Menu copied as CSV.')),
      );
    }
  }
}

class _MenuTab extends ConsumerWidget {
  const new();

  static const twoPaneBreakpoint = 900.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menus = ref.watch(merchantMenusProvider);
    return switch (menus) {
      AsyncData(:final value) => LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= twoPaneBreakpoint;
          final tree = _Tree(menus: value, pushEditors: !wide);
          if (!wide) return tree;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 380, child: tree),
              VerticalDivider(width: 1, color: context.tokens.line),
              Expanded(child: NodeEditor(menus: value)),
            ],
          );
        },
      ),
      AsyncError() => EmptyState(
        icon: Prime29Icons.warning,
        title: "We couldn't load the menu",
        message: 'Check the connection and try again.',
        actionLabel: 'Try again',
        onAction: () => ref.invalidate(merchantMenusProvider),
      ),
      _ => const Center(child: CircularProgressIndicator.adaptive()),
    };
  }
}

class _Tree extends ConsumerStatefulWidget {
  const new({required this.menus, required this.pushEditors});

  final List<Menu> menus;
  final bool pushEditors;

  @override
  ConsumerState<_Tree> createState() => _TreeState();
}

class _TreeState extends ConsumerState<_Tree> {
  String _query = '';

  List<MenuTreeNode> _nodes(DateTime now) {
    final q = _query.trim().toLowerCase();
    bool hit(String s) => q.isEmpty || s.toLowerCase().contains(q);
    return [
      for (final m in widget.menus)
        MenuTreeNode(
          id: 'menu:${m.id}',
          label: m.name,
          subtitle: m.menuSchedules.isEmpty ? 'All day' : 'Scheduled',
          children: [
            for (final c in m.categories)
              if (hit(c.name) || c.items.any((i) => hit(i.name)))
                MenuTreeNode(
                  id: 'cat:${c.id}',
                  label: c.name,
                  subtitle: '${c.items.length} items',
                  children: [
                    for (final i in c.items)
                      if (hit(i.name) || hit(c.name))
                        MenuTreeNode(
                          id: 'item:${i.id}',
                          label: i.name,
                          subtitle: [
                            Money(i.priceCents).format(),
                            if (!i.active) 'Hidden from menu',
                            if (i.hidden) 'Hidden here',
                          ].join(' · '),
                          soldOut: i.isSoldOut(now),
                        ),
                  ],
                ),
          ],
        ),
    ];
  }

  void _reorder(String? parentId, int oldIndex, int newIndex) {
    final ctl = ref.read(menuControllerProvider);
    List<String> move(List<String> ids) {
      final list = [...ids];
      final id = list.removeAt(oldIndex);
      list.insert(newIndex > oldIndex ? newIndex - 1 : newIndex, id);
      return list;
    }

    if (parentId == null) {
      unawaited(
        ctl.reorder('menus', move([for (final m in widget.menus) m.id])),
      );
    } else if (parentId.startsWith('menu:')) {
      final m = widget.menus.firstWhere((m) => 'menu:${m.id}' == parentId);
      unawaited(
        ctl.reorder('categories', move([for (final c in m.categories) c.id])),
      );
    } else if (parentId.startsWith('cat:')) {
      final c = widget.menus
          .expand((m) => m.categories)
          .firstWhere((c) => 'cat:${c.id}' == parentId);
      unawaited(ctl.reorder('items', move([for (final i in c.items) i.id])));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final manager = canManage(ref.watch(effectiveRoleProvider));
    final selected = ref.watch(selectedMenuNodeProvider);
    final now = DateTime.now();
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.all(s.s3),
          child: SearchField(
            hint: 'Search items',
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: widget.menus.isEmpty
              ? EmptyState(
                  icon: Prime29Icons.food,
                  title: 'No menu yet',
                  message: 'Add a menu, or import one from a spreadsheet.',
                  actionLabel: manager ? 'Add a menu' : null,
                  onAction: manager
                      ? () => unawaited(addMenu(context, ref, widget.menus))
                      : null,
                )
              : SingleChildScrollView(
                  child: MenuTree(
                    nodes: _nodes(now),
                    selectedId: selected,
                    readOnlyReorder: !manager || _query.isNotEmpty,
                    onSelect: (id) {
                      ref.read(selectedMenuNodeProvider.notifier).select(id);
                      if (widget.pushEditors) {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const _EditorPage(),
                          ),
                        );
                      }
                    },
                    onReorder: _reorder,
                    onSoldOutChanged: (id, soldOut) => unawaited(
                      _toggleSoldOut(context, id.substring(5), soldOut),
                    ),
                  ),
                ),
        ),
        if (manager && widget.menus.isNotEmpty)
          Padding(
            padding: EdgeInsets.all(s.s3),
            child: SecondaryButton(
              label: 'Add menu',
              icon: Prime29Icons.plus,
              onPressed: () => unawaited(addMenu(context, ref, widget.menus)),
            ),
          ),
      ],
    );
  }

  /// Sold out asks "until tomorrow / indefinitely"; back on sale is instant.
  Future<void> _toggleSoldOut(
    BuildContext context,
    String itemId,
    bool soldOut,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final ctl = ref.read(menuControllerProvider);
    SoldOutFor? d;
    if (soldOut) {
      d = await pickSoldOut(context);
      if (d == null) return;
    }
    final err = await ctl.setSoldOut(itemId, d);
    if (err != null) messenger.showSnackBar(SnackBar(content: Text(err)));
  }
}

/// "Until tomorrow" or "Indefinitely" (PRD §5.4).
Future<SoldOutFor?> pickSoldOut(BuildContext context) =>
    showModalBottomSheet<SoldOutFor>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Prime29Icons.clock),
              title: const Text('Sold out until tomorrow'),
              onTap: () => Navigator.pop(sheet, SoldOutFor.today),
            ),
            ListTile(
              leading: const Icon(Prime29Icons.pause),
              title: const Text('Sold out until I turn it back on'),
              onTap: () => Navigator.pop(sheet, SoldOutFor.indefinitely),
            ),
          ],
        ),
      ),
    );

Future<void> addMenu(
  BuildContext context,
  WidgetRef ref,
  List<Menu> menus,
) async {
  final name = await promptText(context, title: 'New menu', label: 'Name');
  if (name == null) return;
  final r = await ref.read(menuControllerProvider).save('menus', {
    'name': name,
    'position': menus.length,
  });
  if (r.id != null) {
    ref.read(selectedMenuNodeProvider.notifier).select('menu:${r.id}');
  } else if (context.mounted && r.error != null) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(r.error!)));
  }
}

/// Small text prompt dialog.
Future<String?> promptText(
  BuildContext context, {
  required String title,
  required String label,
  String initial = '',
}) async {
  final controller = TextEditingController(text: initial);
  final result = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Prime29TextField(
        label: label,
        controller: controller,
        textCapitalization: TextCapitalization.words,
        onSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  controller.dispose();
  return (result == null || result.isEmpty) ? null : result;
}

/// Right pane / pushed page: the editor for the selected node.
class NodeEditor extends ConsumerWidget {
  const new({required this.menus, super.key});

  final List<Menu> menus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(selectedMenuNodeProvider);
    if (id == null) {
      return const EmptyState(
        icon: Prime29Icons.edit,
        title: 'Pick something to edit',
        message: 'Choose a menu, category or item on the left.',
      );
    }
    final key = id.substring(id.indexOf(':') + 1);
    if (id.startsWith('menu:')) {
      final m = menus.where((m) => m.id == key).firstOrNull;
      return m == null
          ? const SizedBox.shrink()
          : MenuEditor(key: ValueKey(id), menu: m);
    }
    if (id.startsWith('cat:')) {
      for (final m in menus) {
        for (final c in m.categories) {
          if (c.id == key) {
            return CategoryEditor(key: ValueKey(id), menuId: m.id, category: c);
          }
        }
      }
      return const SizedBox.shrink();
    }
    for (final m in menus) {
      for (final c in m.categories) {
        for (final i in c.items) {
          if (i.id == key) {
            return ItemEditor(
              key: ValueKey(id),
              item: i,
              categories: [for (final mm in menus) ...mm.categories],
            );
          }
        }
      }
    }
    return const SizedBox.shrink();
  }
}

class _EditorPage extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menus = ref.watch(merchantMenusProvider).value ?? const <Menu>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Edit')),
      body: NodeEditor(menus: menus),
    );
  }
}

const _importIntro =
    'Items are matched by menu, category and name: new ones are '
    'added, existing ones updated.';
