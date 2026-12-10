import 'package:flutter_test/flutter_test.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';

void main() {
  List<Map<String, dynamic>> comps(Map<String, List<String>> m) => [
    for (final e in m.entries)
      {
        'longText': e.value[0],
        'shortText': e.value[1],
        'types': [e.key],
      },
  ];

  test('parses a US street address', () {
    final a = PlacesClient.parseComponents(
      comps({
        'street_number': ['221', '221'],
        'route': ['Washington Street', 'Washington St'],
        'subpremise': ['4B', '4B'],
        'locality': ['Hoboken', 'Hoboken'],
        'administrative_area_level_1': ['New Jersey', 'NJ'],
        'postal_code': ['07030', '07030'],
      }),
      lat: 40.74,
      lng: -74.03,
      longKey: 'longText',
      shortKey: 'shortText',
    );
    expect(a.line1, '221 Washington St');
    expect(a.line2, '4B');
    expect(a.cityLine, 'Hoboken, NJ 07030');
  });

  test('rejects partial addresses', () {
    expect(
      () => PlacesClient.parseComponents(
        comps({
          'locality': ['Hoboken', 'Hoboken'],
        }),
        lat: 0,
        lng: 0,
        longKey: 'longText',
        shortKey: 'shortText',
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });
}
