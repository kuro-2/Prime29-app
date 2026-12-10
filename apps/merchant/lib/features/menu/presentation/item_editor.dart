import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/menu/application/menu_controller.dart';
import 'package:merchant/features/menu/domain/menu_csv.dart';
import 'package:merchant/features/menu/presentation/menu_screen.dart';
import 'package:merchant/features/menu/presentation/section_editors.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

String _label(String key) =>
    (key[0].toUpperCase() + key.substring(1)).replaceAll('_', ' ');

/// Item editor (PRD §5.4) with a live customer-style preview on top.
/// Staff see it read-only apart from the sold-out switch.
class ItemEditor extends ConsumerStatefulWidget {
  const new({required this.item, required this.categories, super.key});

  final MenuItem item;
  final List<MenuCategory> categories;

  @override
  ConsumerState<ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends ConsumerState<ItemEditor> {
  MenuItem get i => widget.item;

  late final _name = TextEditingController(text: i.name);
  late final _description = TextEditingController(text: i.description ?? '');
  late final _price = TextEditingController(text: centsText(i.basePriceCents));
  late final _calories = TextEditingController(text: '${i.calories ?? ''}');
  late final _localPrice = TextEditingController(
    text: i.locationPriceCents == null ? '' : centsText(i.locationPriceCents!),
  );
  late final Set<String> _allergens = {...i.allergens};
  late final Set<String> _dietary = {...i.dietary};
  late final Set<String> _badges = {...i.badges};
  late final Set<FulfillmentMode> _modes = {...i.modes};
  late bool _active = i.active;
  late bool _hiddenHere = i.hidden;
  late String? _categoryId = i.categoryId;
  late List<String> _groups = [for (final g in i.modifierGroups) g.id];
  bool _saving = false;
  bool _uploading = false;

  @override
  void dispose() {
    for (final c in [_name, _description, _price, _calories, _localPrice]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final price = parsePriceCents(_price.text);
    final local = _localPrice.text.trim().isEmpty
        ? null
        : parsePriceCents(_localPrice.text);
    if (_name.text.trim().isEmpty || price == null) {
      reportError(context, 'Enter a name and a price like 12.99.');
      return;
    }
    if (_localPrice.text.trim().isNotEmpty && local == null) {
      reportError(
        context,
        'Enter the store price like 12.99, or leave it blank.',
      );
      return;
    }
    if (_modes.isEmpty) {
      reportError(context, 'Show it for at least one of delivery or pickup.');
      return;
    }
    setState(() => _saving = true);
    final ctl = ref.read(menuControllerProvider);
    final r = await ctl.save('items', {
      'id': i.id,
      'category_id': _categoryId,
      'name': _name.text.trim(),
      'description': _description.text.trim().isEmpty
          ? null
          : _description.text.trim(),
      'base_price_cents': price,
      'calories': int.tryParse(_calories.text.trim()),
      'allergens': _allergens.toList(),
      'dietary': _dietary.toList(),
      'badges': _badges.toList(),
      'modes': [for (final m in _modes) m.name],
      'active': _active,
    });
    var err = r.error;
    err ??= await ctl.setItemGroups(i.id, _groups);
    if (local != i.locationPriceCents || _hiddenHere != i.hidden) {
      err ??= await ctl.saveOverride(i.id, local, _hiddenHere);
    }
    if (!mounted) return;
    setState(() => _saving = false);
    reportError(context, err, ok: 'Saved — live on your menu');
  }

  Future<void> _photo() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    setState(() => _uploading = true);
    final err = await ref
        .read(menuControllerProvider)
        .uploadPhoto(i.id, await picked.readAsBytes());
    if (!mounted) return;
    setState(() => _uploading = false);
    reportError(context, err, ok: 'Photo updated');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final t = context.text;
    final manager = canManage(ref.watch(effectiveRoleProvider));
    final now = ref.watch(clockProvider)();
    final soldOut = i.isSoldOut(now);
    final library = ref.watch(modifierGroupsProvider).value ?? const [];
    final preview = MenuItemTile(
      name: _name.text.isEmpty ? 'Item name' : _name.text,
      price: Money(
        parsePriceCents(
              _localPrice.text.isEmpty ? _price.text : _localPrice.text,
            ) ??
            0,
      ).format(),
      description: _description.text.isEmpty ? null : _description.text,
      imageUrl: mediaUrl(i.imagePath, width: 400),
      calories: _calories.text.isEmpty ? null : '${_calories.text} cal',
      badges: [for (final b in _badges) _label(b)],
      soldOut: soldOut,
      onTap: () {},
    );

    return EditorFrame(
      onSave: manager ? _save : null,
      saving: _saving,
      children: [
        Text('Customer preview', style: t.label),
        SizedBox(height: s.s2),
        IgnorePointer(child: preview),
        SizedBox(height: s.s4),
        ToggleRow(
          label: 'Sold out',
          help: soldOut
              ? (i.soldOutUntil!.year > 2900
                    ? 'Until you turn it back on'
                    : 'Until ${UsFormat.dayTime(i.soldOutUntil!, now: now)}')
              : 'Staff can 86 items during a rush.',
          value: soldOut,
          onChanged: (v) async {
            SoldOutFor? d;
            if (v) {
              d = await pickSoldOut(context);
              if (d == null) return;
            }
            final err = await ref
                .read(menuControllerProvider)
                .setSoldOut(i.id, d);
            if (context.mounted) reportError(context, err);
          },
        ),
        if (!manager)
          Padding(
            padding: EdgeInsets.only(top: s.s3),
            child: const InfoBanner(
              message: 'Ask a manager to change prices or details.',
            ),
          )
        else ...[
          SizedBox(height: s.s4),
          Row(
            children: [
              SecondaryButton(
                label: i.imagePath == null ? 'Add photo' : 'Change photo',
                icon: Prime29Icons.camera,
                expand: false,
                onPressed: _uploading ? null : () => unawaited(_photo()),
              ),
              if (_uploading) ...[
                SizedBox(width: s.s3),
                const CircularProgressIndicator.adaptive(),
              ],
            ],
          ),
          SizedBox(height: s.s1),
          Text(
            'Cropped to 4:3 and optimized automatically.',
            style: t.bodyS.copyWith(color: context.tokens.inkMuted),
          ),
          SizedBox(height: s.s4),
          Prime29TextField(
            label: 'Name',
            controller: _name,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => setState(() {}),
          ),
          SizedBox(height: s.s3),
          Prime29TextField(
            label: 'Description',
            controller: _description,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
          ),
          SizedBox(height: s.s3),
          Row(
            children: [
              Expanded(
                child: Prime29TextField(
                  label: 'Price',
                  prefix: const Text(r'$'),
                  controller: _price,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              SizedBox(width: s.s3),
              Expanded(
                child: Prime29TextField(
                  label: 'Calories',
                  controller: _calories,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          SizedBox(height: s.s3),
          DropdownButtonFormField<String?>(
            initialValue: _categoryId,
            decoration: const InputDecoration(labelText: 'Category'),
            items: [
              const DropdownMenuItem(child: Text('No category')),
              for (final c in widget.categories)
                DropdownMenuItem(value: c.id, child: Text(c.name)),
            ],
            onChanged: (v) => setState(() => _categoryId = v),
          ),
          _chips('Allergens (top 9)', usAllergens, _allergens),
          _chips('Dietary', dietaryTags, _dietary),
          _chips('Badges', itemBadges, _badges),
          SizedBox(height: s.s4),
          Text('Show for', style: t.label),
          SizedBox(height: s.s2),
          Wrap(
            spacing: s.s2,
            children: [
              for (final m in FulfillmentMode.values)
                Prime29Chip(
                  label: _label(m.name),
                  selected: _modes.contains(m),
                  onSelected: (on) =>
                      setState(() => on ? _modes.add(m) : _modes.remove(m)),
                ),
            ],
          ),
          SizedBox(height: s.s4),
          ToggleRow(
            label: 'On the menu',
            help: 'Turn off to hide it everywhere without deleting.',
            value: _active,
            onChanged: (v) => setState(() => _active = v),
          ),
          SectionHeader(
            title:
                'At ${ref.watch(workplaceProvider)?.locationName ?? 'this '
                        'store'}',
          ),
          Prime29TextField(
            label: 'Store price (optional)',
            helper: 'Leave blank to use the main price.',
            prefix: const Text(r'$'),
            controller: _localPrice,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
          ),
          ToggleRow(
            label: 'Hide at this store',
            value: _hiddenHere,
            onChanged: (v) => setState(() => _hiddenHere = v),
          ),
          const SectionHeader(title: 'Options'),
          for (final g in library)
            CheckRow(
              label: g.name,
              subtitle: g.required ? 'Required' : 'Optional',
              selected: _groups.contains(g.id),
              onTap: () => setState(
                () => _groups = _groups.contains(g.id)
                    ? ([..._groups]..remove(g.id))
                    : [..._groups, g.id],
              ),
            ),
          if (library.isEmpty)
            Text(
              'Create option groups (sizes, toppings) in Modifier groups.',
              style: t.bodyM.copyWith(color: context.tokens.inkMuted),
            ),
          SizedBox(height: s.s5),
          SecondaryButton(
            label: 'Duplicate item',
            icon: Prime29Icons.copy,
            onPressed: () async {
              final r = await ref.read(menuControllerProvider).duplicateItem(i);
              if (!context.mounted) return;
              reportError(
                context,
                r.error,
                ok: 'Copy added (hidden until you turn it on)',
              );
              if (r.id != null) {
                ref
                    .read(selectedMenuNodeProvider.notifier)
                    .select('item:${r.id}');
              }
            },
          ),
          SizedBox(height: s.s3),
          DestructiveButton(
            label: 'Delete item',
            onPressed: () async {
              if (!await confirmDelete(
                context,
                'Delete "${i.name}"?',
                'Past orders keep their copy. To hide it for now, turn off '
                    '"On the menu" instead.',
              )) {
                return;
              }
              final err = await ref
                  .read(menuControllerProvider)
                  .delete('items', i.id);
              ref.read(selectedMenuNodeProvider.notifier).select(null);
              if (context.mounted) reportError(context, err);
            },
          ),
        ],
      ],
    );
  }

  Widget _chips(String title, List<String> options, Set<String> selected) {
    final s = context.space;
    return Padding(
      padding: EdgeInsets.only(top: s.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: context.text.label),
          SizedBox(height: s.s2),
          Wrap(
            spacing: s.s2,
            runSpacing: s.s2,
            children: [
              for (final o in options)
                Prime29Chip(
                  label: _label(o),
                  selected: selected.contains(o),
                  onSelected: (on) =>
                      setState(() => on ? selected.add(o) : selected.remove(o)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
