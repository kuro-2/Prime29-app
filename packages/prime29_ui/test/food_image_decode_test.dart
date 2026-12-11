import 'package:flutter_test/flutter_test.dart';
import 'package:prime29_ui/src/components/food_image.dart';

void main() {
  test('decodes at drawn size', () {
    expect(decodeWidth(120, 3), 360);
    expect(decodeWidth(100.2, 2), 201);
    expect(decodeWidth(double.infinity, 3), isNull);
    expect(decodeWidth(0, 2), isNull);
  });
}
