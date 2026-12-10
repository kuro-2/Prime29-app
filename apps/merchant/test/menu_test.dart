import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:merchant/features/menu/application/menu_controller.dart';
import 'package:merchant/features/menu/domain/menu_csv.dart';
import 'package:prime29_core/prime29_core.dart';

void main() {
  group('CSV import', () {
    test('reads rows, prices, lists and the active flag', () {
      const csv =
          'menu,category,item,description,price,calories,allergens,dietary,'
          'badges,active\n'
          // CSV rows are split across literals at commas, not spaces.
          // ignore: missing_whitespace_between_adjacent_strings
          r'All day,Pizza,Margherita,"Tomato, basil",$14.99,900,milk|wheat,'
          'vegetarian,popular,yes\n'
          ',Drinks,Soda,,2,140,,,,no\n';
      final r = parseMenuCsv(csv);
      expect(r.errors, isEmpty);
      expect(r.rows, hasLength(2));
      final m = r.rows.first;
      expect(m.menu, 'All day');
      expect(m.description, 'Tomato, basil');
      expect(m.priceCents, 1499);
      expect(m.allergens, ['milk', 'wheat']);
      expect(m.badges, ['popular']);
      expect(r.rows.last.menu, 'Menu');
      expect(r.rows.last.priceCents, 200);
      expect(r.rows.last.active, isFalse);
    });

    test('column order is free; bad rows are skipped with line numbers', () {
      const csv =
          'item,price,category,allergens\n'
          'Wings,abc,Starters,\n'
          'Nachos,9.5,Starters,gluten\n'
          ',4,Starters,\n'
          'Fries,4.25,Sides,\n';
      final r = parseMenuCsv(csv);
      expect(r.rows.map((x) => x.item), ['Fries']);
      expect(r.rows.single.priceCents, 425);
      expect(r.errors, hasLength(3));
      expect(r.errors.first, startsWith('Line 2:'));
      expect(r.errors[1], contains('unknown allergen gluten'));
    });

    test('missing required columns are reported', () {
      expect(parseMenuCsv('name,cost\nA,1').errors, isNotEmpty);
      expect(parseMenuCsv('').errors, ['The file is empty.']);
    });

    test('export round-trips through import', () {
      const menus = [
        Menu(
          id: 'm',
          name: 'All day',
          categories: [
            MenuCategory(
              id: 'c',
              name: 'Pizza',
              items: [
                MenuItem(
                  id: 'i',
                  restaurantId: 'r',
                  name: 'Pepperoni, large',
                  basePriceCents: 1805,
                  calories: 1100,
                  allergens: ['milk', 'wheat'],
                ),
              ],
            ),
          ],
        ),
      ];
      final back = parseMenuCsv(exportMenuCsv(menus));
      expect(back.errors, isEmpty);
      final row = back.rows.single;
      expect(row.item, 'Pepperoni, large');
      expect(row.priceCents, 1805);
      expect(row.calories, 1100);
      expect(row.allergens, ['milk', 'wheat']);
    });

    test('prices parse strictly', () {
      expect(parsePriceCents(r'$1,234.5'), 123450);
      expect(parsePriceCents('0.05'), 5);
      expect(parsePriceCents('1.234'), isNull);
      expect(parsePriceCents('-1'), isNull);
    });
  });

  group('menu rules', () {
    const items = [
      MenuItem(id: 'a', restaurantId: 'r', name: 'A', basePriceCents: 1000),
      MenuItem(id: 'b', restaurantId: 'r', name: 'B', basePriceCents: 30),
    ];

    test('bulk price by percent rounds to the cent', () {
      expect(bulkPrices(items, percent: 5), {'a': 1050, 'b': 32});
    });

    test('bulk price by dollars never goes below zero', () {
      expect(bulkPrices(items, deltaCents: -50), {'a': 950, 'b': 0});
    });

    test('sold out until tomorrow is 4 AM next day', () {
      final now = DateTime(2030, 7, 2, 21, 15);
      expect(soldOutUntil(SoldOutFor.today, now: now), DateTime(2030, 7, 3, 4));
      expect(soldOutUntil(null, now: now), isNull);
      expect(soldOutUntil(SoldOutFor.indefinitely)!.year, 2999);
    });

    test('photos are cropped to 4:3 JPEG', () {
      expect(
        () => cropItemPhoto(Uint8List.fromList([1, 2, 3])),
        throwsA(isA<ValidationFailure>()),
      );
      final wide = img.encodePng(img.Image(width: 1600, height: 600));
      final out = img.decodeJpg(cropItemPhoto(wide))!;
      expect(out.width / out.height, closeTo(4 / 3, 0.01));
      expect(out.width, 800);
    });
  });
}
