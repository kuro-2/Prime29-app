import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/src/supabase/failures.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase Auth: phone OTP, email OTP / password, Apple and Google (native
/// ID tokens obtained by the app's platform plugins), sign-out, profile.
class AuthRepository {
  new(this._db);

  final SupabaseClient _db;

  GoTrueClient get _auth => _db.auth;

  Stream<AuthState> get authChanges => _auth.onAuthStateChange;

  User? get currentUser => _auth.currentUser;

  bool get isSignedIn => _auth.currentSession != null;

  /// Sends a 6-digit SMS code. [e164] like "+12015550101".
  Future<Result<void>> sendPhoneCode(String e164) =>
      guard(() => _auth.signInWithOtp(phone: e164));

  Future<Result<void>> verifyPhoneCode(String e164, String code) =>
      guard(() async {
        await _auth.verifyOTP(phone: e164, token: code, type: OtpType.sms);
      });

  Future<Result<void>> sendEmailCode(String email) =>
      guard(() => _auth.signInWithOtp(email: email, shouldCreateUser: true));

  Future<Result<void>> verifyEmailCode(String email, String code) =>
      guard(() async {
        await _auth.verifyOTP(email: email, token: code, type: OtpType.email);
      });

  Future<Result<void>> signInWithPassword(String email, String password) =>
      guard(() async {
        await _auth.signInWithPassword(email: email, password: password);
      });

  /// Sign in with Apple / Google using a native ID token.
  Future<Result<void>> signInWithIdToken({
    required OAuthProvider provider,
    required String idToken,
    String? accessToken,
    String? nonce,
  }) => guard(() async {
    await _auth.signInWithIdToken(
      provider: provider,
      idToken: idToken,
      accessToken: accessToken,
      nonce: nonce,
    );
  });

  Future<Result<void>> signOut() => guard(_auth.signOut);

  Future<Result<Profile>> currentProfile() => guard(() async {
    final uid = _auth.currentUser?.id;
    if (uid == null) throw const AuthFailure('Sign in to continue.');
    final row = await _db.from('profiles').select().eq('id', uid).single();
    return Profile.fromJson(row);
  });

  /// Updates editable profile fields; consent flags are explicit (TCPA).
  Future<Result<Profile>> updateProfile(Profile profile) => guard(() async {
    final row = await _db
        .from('profiles')
        .update({
          'full_name': profile.fullName,
          'birthday': profile.birthday?.toIso8601String().substring(0, 10),
          'marketing_push': profile.marketingPush,
          'marketing_email': profile.marketingEmail,
          'marketing_sms': profile.marketingSms,
          'sms_transactional': profile.smsTransactional,
        })
        .eq('id', profile.id)
        .select()
        .single();
    return Profile.fromJson(row);
  });

  /// CCPA export: everything we hold about the signed-in user (JSON).
  Future<Result<Map<String, dynamic>>> exportMyData() => guard(() async {
    final data = await _db.rpc<dynamic>('export_my_data');
    return (data as Map).cast<String, dynamic>();
  });

  /// Why the account can't be deleted yet (empty = it can). Codes:
  /// `active_order`, `sole_owner`.
  Future<Result<List<String>>> deletionBlockers() => guard(() async {
    final data = await _db.rpc<dynamic>('account_deletion_blockers');
    return [for (final b in (data as List? ?? const [])) b as String];
  });

  /// Deletes the account for good (orders are kept, anonymised, for the
  /// restaurants' records), then signs out locally.
  Future<Result<void>> deleteAccount() => guard(() async {
    try {
      await _db.functions.invoke(
        'delete_account',
        body: const {'confirm': 'DELETE'},
      );
    } on FunctionException catch (e) {
      final d = e.details;
      final err = d is Map && d['error'] is Map ? d['error'] as Map : null;
      final message = err?['message'] as String?;
      if (e.status == 409 && message != null) throw ValidationFailure(message);
      if (e.status == 401) {
        throw const AuthFailure('Sign in again to delete your account.');
      }
      throw UnknownFailure(cause: e);
    }
    await _auth.signOut();
  });

  /// Merchant app: the restaurants this user works at.
  Future<Result<List<Membership>>> myMemberships() => guard(() async {
    final uid = _auth.currentUser?.id;
    if (uid == null) throw const AuthFailure('Sign in to continue.');
    final rows = await _db
        .from('restaurant_members')
        .select('id, restaurant_id, role, location_ids, active')
        .eq('user_id', uid)
        .eq('active', true);
    return rows.map(Membership.fromJson).toList();
  });
}
