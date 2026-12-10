import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/src/supabase/failures.dart';

/// A US address with coordinates, ready to save or use for discovery.
class ResolvedAddress {
  const new({
    required this.line1,
    required this.city,
    required this.state,
    required this.zip,
    required this.lat,
    required this.lng,
    this.line2,
  });

  factory fromJson(Map<String, dynamic> j) => ResolvedAddress(
    line1: j['line1'] as String,
    line2: j['line2'] as String?,
    city: j['city'] as String,
    state: j['state'] as String,
    zip: j['zip'] as String,
    lat: (j['lat'] as num).toDouble(),
    lng: (j['lng'] as num).toDouble(),
  );

  factory fromAddress(Address a) => ResolvedAddress(
    line1: a.line1,
    line2: a.line2,
    city: a.city,
    state: a.state,
    zip: a.zip,
    lat: a.lat ?? 0,
    lng: a.lng ?? 0,
  );

  final String line1;
  final String? line2;
  final String city;
  final String state;
  final String zip;
  final double lat;
  final double lng;

  String get shortLine => line1;
  String get cityLine => '$city, $state $zip';

  Map<String, dynamic> toJson() => {
    'line1': line1,
    'line2': ?line2,
    'city': city,
    'state': state,
    'zip': zip,
    'lat': lat,
    'lng': lng,
  };
}

/// One autocomplete suggestion.
class PlaceSuggestion {
  const new({
    required this.placeId,
    required this.primary,
    required this.secondary,
  });

  final String placeId;
  final String primary;
  final String secondary;
}

/// Google Places (New) autocomplete + details and reverse geocoding.
///
/// Uses the app's restricted Maps key. Without a key ([isConfigured] false)
/// the app offers manual entry of demo addresses instead.
class PlacesClient {
  new(this._apiKey, {http.Client? client}) : _http = client ?? http.Client();

  final String _apiKey;
  final http.Client _http;

  bool get isConfigured => _apiKey.isNotEmpty;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'X-Goog-Api-Key': _apiKey,
  };

  Future<Result<List<PlaceSuggestion>>> autocomplete(
    String input, {
    required String sessionToken,
    double? biasLat,
    double? biasLng,
  }) => guard(() async {
    if (!isConfigured || input.trim().length < 3) return const [];
    final res = await _http.post(
      Uri.parse('https://places.googleapis.com/v1/places:autocomplete'),
      headers: _headers,
      body: jsonEncode({
        'input': input,
        'sessionToken': sessionToken,
        'includedRegionCodes': ['us'],
        'includedPrimaryTypes': ['street_address', 'premise', 'subpremise'],
        if (biasLat != null && biasLng != null)
          'locationBias': {
            'circle': {
              'center': {'latitude': biasLat, 'longitude': biasLng},
              'radius': 50000.0,
            },
          },
      }),
    );
    _check(res);
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    return [
      for (final s in (body['suggestions'] as List? ?? const []))
        if ((s as Map)['placePrediction'] case final Map<String, dynamic> p)
          PlaceSuggestion(
            placeId: p['placeId'] as String,
            primary:
                ((p['structuredFormat'] as Map?)?['mainText'] as Map?)?['text']
                    as String? ??
                '',
            secondary:
                ((p['structuredFormat'] as Map?)?['secondaryText']
                        as Map?)?['text']
                    as String? ??
                '',
          ),
    ];
  });

  Future<Result<ResolvedAddress>> details(
    String placeId, {
    required String sessionToken,
  }) => guard(() async {
    final res = await _http.get(
      Uri.parse(
        'https://places.googleapis.com/v1/places/$placeId'
        '?sessionToken=$sessionToken',
      ),
      headers: {..._headers, 'X-Goog-FieldMask': 'addressComponents,location'},
    );
    _check(res);
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final loc = body['location'] as Map<String, dynamic>;
    return parseComponents(
      (body['addressComponents'] as List).cast<Map<String, dynamic>>(),
      lat: (loc['latitude'] as num).toDouble(),
      lng: (loc['longitude'] as num).toDouble(),
      longKey: 'longText',
      shortKey: 'shortText',
    );
  });

  /// "Use my location": coordinates → street address.
  Future<Result<ResolvedAddress>> reverseGeocode(double lat, double lng) =>
      guard(() async {
        final res = await _http.get(
          Uri.parse(
            'https://maps.googleapis.com/maps/api/geocode/json'
            '?latlng=$lat,$lng&result_type=street_address|premise&key=$_apiKey',
          ),
        );
        _check(res);
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        final results = body['results'] as List? ?? const [];
        if (results.isEmpty) {
          throw const NotFoundFailure(
            "We couldn't find a street address here.",
          );
        }
        final first = results.first as Map<String, dynamic>;
        return parseComponents(
          (first['address_components'] as List).cast<Map<String, dynamic>>(),
          lat: lat,
          lng: lng,
          longKey: 'long_name',
          shortKey: 'short_name',
        );
      });

  void _check(http.Response res) {
    if (res.statusCode >= 400) {
      throw NetworkFailure(cause: 'HTTP ${res.statusCode}');
    }
  }

  /// Google address components → US address (pure; unit-tested).
  static ResolvedAddress parseComponents(
    List<Map<String, dynamic>> components, {
    required double lat,
    required double lng,
    required String longKey,
    required String shortKey,
  }) {
    String? part(String type, {bool short = false}) {
      for (final c in components) {
        if ((c['types'] as List).contains(type)) {
          return c[short ? shortKey : longKey] as String?;
        }
      }
      return null;
    }

    final number = part('street_number');
    final route = part('route', short: true);
    final line1 = [number, route].whereType<String>().join(' ');
    final city =
        part('locality') ??
        part('sublocality') ??
        part('postal_town') ??
        part('administrative_area_level_3') ??
        '';
    final state = part('administrative_area_level_1', short: true) ?? '';
    final zip = part('postal_code') ?? '';
    if (line1.isEmpty || state.length != 2 || zip.isEmpty) {
      throw const ValidationFailure('Please choose a full street address.');
    }
    return ResolvedAddress(
      line1: line1,
      line2: part('subpremise'),
      city: city,
      state: state,
      zip: zip,
      lat: lat,
      lng: lng,
    );
  }
}
