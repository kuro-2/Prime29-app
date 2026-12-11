import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prime29_data/prime29_data.dart';

void main() {
  test('sends nothing without a key', () async {
    var calls = 0;
    Analytics(
      apiKey: '',
      client: MockClient((_) async {
        calls++;
        return http.Response('{}', 200);
      }),
    ).track(AnalyticsEvent.purchase, {'value_cents': 2430});
    await Future<void>.delayed(Duration.zero);
    expect(calls, 0);
  });

  test('captures events with the user id only', () async {
    final sent = <Map<String, dynamic>>[];
    final a =
        Analytics(
            apiKey: 'phc_test',
            anonymousId: 'anon-1',
            superProperties: const {'app': 'customer'},
            client: MockClient((req) async {
              sent.add(jsonDecode(req.body) as Map<String, dynamic>);
              return http.Response('{}', 200);
            }),
          )
          ..track(AnalyticsEvent.viewItem, {'item_id': 'i1'})
          ..identify('user-1')
          ..track(AnalyticsEvent.addToCart);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(sent.map((e) => e['event']), [
      'view_item',
      r'$identify',
      'add_to_cart',
    ]);
    expect(sent.first['distinct_id'], 'anon-1');
    expect(sent.first['properties'], containsPair('app', 'customer'));
    expect(sent[1]['properties'], containsPair(r'$anon_distinct_id', 'anon-1'));
    expect(sent.last['distinct_id'], 'user-1');
    a.reset();
    expect(a.distinctId, 'anon-1');
  });

  test('event names', () {
    expect(AnalyticsEvent.values.map((e) => e.wire), [
      'view_item',
      'add_to_cart',
      'begin_checkout',
      'purchase',
      'reward_redeemed',
    ]);
  });
}
