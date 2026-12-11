import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/src/supabase/failures.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// App-wide switches read at launch (feature flags are public).
class AppRepository {
  new(this._db);

  final SupabaseClient _db;

  /// The `min_app_version` payload when that flag is on, else null.
  Future<Result<Map<String, dynamic>?>> minimumVersion() => guard(() async {
    final row = await _db
        .from('feature_flags')
        .select('enabled, payload')
        .eq('key', 'min_app_version')
        .maybeSingle();
    if (row == null || row['enabled'] != true) return null;
    return (row['payload'] as Map?)?.cast<String, dynamic>();
  });
}
