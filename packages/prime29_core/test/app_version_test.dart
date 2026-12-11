import 'package:flutter_test/flutter_test.dart';
import 'package:prime29_core/prime29_core.dart';

void main() {
  test('blocks only builds below the platform minimum', () {
    const payload = {'ios': 12, 'android': '10'};
    expect(
      isBelowMinimumBuild(build: 11, platform: 'ios', payload: payload),
      isTrue,
    );
    expect(
      isBelowMinimumBuild(build: 12, platform: 'ios', payload: payload),
      isFalse,
    );
    expect(
      isBelowMinimumBuild(build: 9, platform: 'android', payload: payload),
      isTrue,
    );
  });

  test('missing or odd payloads never block', () {
    expect(
      isBelowMinimumBuild(build: 1, platform: 'ios', payload: null),
      isFalse,
    );
    expect(
      isBelowMinimumBuild(build: 1, platform: 'web', payload: {'ios': 5}),
      isFalse,
    );
    expect(
      isBelowMinimumBuild(build: 1, platform: 'ios', payload: {'ios': 'x'}),
      isFalse,
    );
    expect(
      isBelowMinimumBuild(build: 0, platform: 'ios', payload: {'ios': 5}),
      isFalse,
    );
  });
}
