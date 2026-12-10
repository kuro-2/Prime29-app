import 'package:csv/csv.dart';
import 'package:prime29_core/prime29_core.dart';

/// Top 9 US allergens (FDA), as stored on items.
const usAllergens = [
  'milk',
  'eggs',
  'fish',
  'shellfish',
  'tree_nuts',
  'peanuts',
  'wheat',
  'soy',
  'sesame',
];

const dietaryTags = ['vegetarian', 'vegan', 'gluten_free', 'halal', 'keto'];
const itemBadges = ['popular', 'new', 'spicy'];

/// Spreadsheet columns, in order. Lists inside a cell use `|`.
const menuCsvHeader = [
  'menu',
  'category',
  'item',
  'description',
  'price',
  'calories',
  'allergens',
  'dietary',
  'badges',
  'active',
];

/// One item row from a menu spreadsheet.
class MenuCsvRow {
  const new({
    required this.menu,
    required this.category,
    required this.item,
    required this.priceCents,
    this.description,
    this.calories,
    this.allergens = const [],
    this.dietary = const [],
    this.badges = const [],
    this.active = true,
  });

  final String menu;
  final String category;
  final String item;
  final String? description;
  final int priceCents;
  final int? calories;
  final List<String> allergens;
  final List<String> dietary;
  final List<String> badges;
  final bool active;
}

/// Parsed rows plus friendly, line-numbered problems.
typedef MenuCsvParse = ({List<MenuCsvRow> rows, List<String> errors});

/// "$12.99", "12.99", "12" → cents. Null when not a price.
int? parsePriceCents(String raw) {
  final s = raw.replaceAll(r'$', '').replaceAll(',', '').trim();
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(s)) return null;
  final parts = s.split('.');
  final cents = parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0'));
  return int.parse(parts[0]) * 100 + cents;
}

String _norm(String s) =>
    s.trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');

List<String> _list(String cell) => [
  for (final p in cell.split(RegExp('[|;]')))
    if (p.trim().isNotEmpty) _norm(p),
];

/// Reads a menu spreadsheet. The header row is required; column order
/// may differ. Rows with problems are skipped and reported.
MenuCsvParse parseMenuCsv(String text) {
  final table = Csv().decode(text.replaceFirst('﻿', ''));
  final errors = <String>[];
  final rows = <MenuCsvRow>[];
  if (table.isEmpty) return (rows: rows, errors: ['The file is empty.']);

  final header = [for (final h in table.first) _norm('$h')];
  final col = {for (final (i, h) in header.indexed) h: i};
  for (final need in const ['category', 'item', 'price']) {
    if (!col.containsKey(need)) {
      errors.add('Missing the "$need" column.');
    }
  }
  if (errors.isNotEmpty) return (rows: rows, errors: errors);

  String cell(List<dynamic> r, String name) {
    final i = col[name];
    if (i == null || i >= r.length) return '';
    return '${r[i] ?? ''}'.trim();
  }

  for (var n = 1; n < table.length; n++) {
    final r = table[n];
    final line = n + 1;
    if (r.every((c) => '${c ?? ''}'.trim().isEmpty)) continue;
    final item = cell(r, 'item');
    final category = cell(r, 'category');
    final price = parsePriceCents(cell(r, 'price'));
    if (item.isEmpty || category.isEmpty) {
      errors.add('Line $line: needs a category and an item name.');
      continue;
    }
    if (price == null) {
      errors.add('Line $line: "${cell(r, 'price')}" isn\'t a price.');
      continue;
    }
    final allergens = _list(cell(r, 'allergens'));
    final unknown = allergens.where((a) => !usAllergens.contains(a));
    if (unknown.isNotEmpty) {
      errors.add(
        'Line $line: unknown allergen ${unknown.join(', ')} '
        '(use ${usAllergens.join(', ')}).',
      );
      continue;
    }
    final calories = cell(r, 'calories');
    final active = cell(r, 'active').toLowerCase();
    rows.add(
      MenuCsvRow(
        menu: cell(r, 'menu').isEmpty ? 'Menu' : cell(r, 'menu'),
        category: category,
        item: item,
        description: cell(r, 'description').isEmpty
            ? null
            : cell(r, 'description'),
        priceCents: price,
        calories: int.tryParse(calories),
        allergens: allergens,
        dietary: _list(cell(r, 'dietary')),
        badges: _list(cell(r, 'badges')),
        active: !const {'no', 'false', '0', 'n'}.contains(active),
      ),
    );
  }
  return (rows: rows, errors: errors);
}

/// The whole menu as a spreadsheet (same columns the importer reads).
String exportMenuCsv(List<Menu> menus) {
  return Csv(lineDelimiter: '\n').encode([
    menuCsvHeader,
    for (final m in menus)
      for (final c in m.categories)
        for (final i in c.items)
          [
            m.name,
            c.name,
            i.name,
            i.description ?? '',
            centsText(i.basePriceCents),
            i.calories ?? '',
            i.allergens.join('|'),
            i.dietary.join('|'),
            i.badges.join('|'),
            if (i.active) 'yes' else 'no',
          ],
  ]);
}

/// 1499 → "14.99" (for editable price fields and CSV).
String centsText(int cents) =>
    '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';
