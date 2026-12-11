import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/reports/domain/ops_text.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';

String? _restaurant(Ref ref) => ref.watch(workplaceProvider)?.restaurantId;

// ------------------------------------------------------------ customers

final FutureProviderFamily<List<CustomerSummary>, String> customersProvider =
    FutureProvider.autoDispose.family<List<CustomerSummary>, String>((
      ref,
      search,
    ) async {
      final r = _restaurant(ref);
      if (r == null) return const [];
      return (await ref
              .watch(opsRepositoryProvider)
              .customers(r, search: search.isEmpty ? null : search, limit: 200))
          .orThrow;
    });

final FutureProviderFamily<CustomerDetail, String> customerDetailProvider =
    FutureProvider.autoDispose.family<CustomerDetail, String>((
      ref,
      userId,
    ) async {
      final r = _restaurant(ref);
      if (r == null) throw const NotFoundFailure();
      return (await ref.watch(opsRepositoryProvider).customer(r, userId))
          .orThrow;
    });

/// Which customer is open in the two-pane layout.
class SelectedCustomer extends Notifier<String?> {
  @override
  String? build() => null;

  // A verb reads better at call sites than a setter here.
  // ignore: use_setters_to_change_properties
  void select(String? id) => state = id;
}

final selectedCustomerProvider = NotifierProvider<SelectedCustomer, String?>(
  SelectedCustomer.new,
);

// ------------------------------------------------------------ reviews

typedef ReviewFilter = ({List<int>? stars, bool onlyComments});

final FutureProviderFamily<List<Review>, ReviewFilter> reviewsProvider =
    FutureProvider.autoDispose.family<List<Review>, ReviewFilter>((
      ref,
      f,
    ) async {
      final r = _restaurant(ref);
      if (r == null) return const [];
      return (await ref
              .watch(opsRepositoryProvider)
              .reviews(r, stars: f.stars, onlyComments: f.onlyComments))
          .orThrow;
    });

final FutureProvider<ReviewSummary?> reviewSummaryProvider =
    FutureProvider.autoDispose<ReviewSummary?>((ref) async {
      final r = _restaurant(ref);
      if (r == null) return null;
      return (await ref.watch(opsRepositoryProvider).reviewSummary(r)).orThrow;
    });

// ------------------------------------------------------------ support

final FutureProviderFamily<List<SupportTicket>, TicketStatus?> ticketsProvider =
    FutureProvider.autoDispose.family<List<SupportTicket>, TicketStatus?>((
      ref,
      status,
    ) async {
      final r = _restaurant(ref);
      if (r == null) return const [];
      return (await ref.watch(opsRepositoryProvider).tickets(r, status: status))
          .orThrow;
    });

// ------------------------------------------------------------ reports

typedef ReportQuery = ({RangePreset preset, String? locationId});

class ReportRange extends Notifier<ReportQuery> {
  @override
  ReportQuery build() => (preset: RangePreset.week, locationId: null);

  void preset(RangePreset p) =>
      state = (preset: p, locationId: state.locationId);

  void location(String? id) => state = (preset: state.preset, locationId: id);
}

final reportRangeProvider = NotifierProvider<ReportRange, ReportQuery>(
  ReportRange.new,
);

final FutureProvider<ReportDashboard?> dashboardProvider =
    FutureProvider.autoDispose<ReportDashboard?>((ref) async {
      final r = _restaurant(ref);
      if (r == null) return null;
      final q = ref.watch(reportRangeProvider);
      final range = rangeFor(q.preset, ref.watch(clockProvider)());
      return (await ref
              .watch(opsRepositoryProvider)
              .dashboard(
                r,
                from: range.from,
                to: range.to,
                locationId: q.locationId,
              ))
          .orThrow;
    });

/// The restaurant's locations for filters and invites.
final FutureProvider<List<({String id, String name})>>
restaurantLocationsProvider =
    FutureProvider.autoDispose<List<({String id, String name})>>((ref) async {
      final r = _restaurant(ref);
      if (r == null) return const [];
      final rows = await ref
          .watch(merchantRepositoryProvider)
          .rows(
            'locations',
            column: 'restaurant_id',
            equals: r,
            orderBy: 'name',
          );
      return [
        for (final l in rows.valueOrNull ?? const <Map<String, dynamic>>[])
          (id: l['id'] as String, name: l['name'] as String),
      ];
    });

final FutureProvider<List<Payout>> payoutsProvider =
    FutureProvider.autoDispose<List<Payout>>((ref) async {
      final r = _restaurant(ref);
      if (r == null) return const [];
      return (await ref.watch(merchantRepositoryProvider).payouts(r)).orThrow;
    });

// ------------------------------------------------------------ team

final FutureProvider<List<StaffMember>> staffProvider =
    FutureProvider.autoDispose<List<StaffMember>>((ref) async {
      final r = _restaurant(ref);
      if (r == null) return const [];
      return (await ref.watch(opsRepositoryProvider).staff(r)).orThrow;
    });

final FutureProvider<List<StaffInvite>> invitesProvider =
    FutureProvider.autoDispose<List<StaffInvite>>((ref) async {
      final r = _restaurant(ref);
      if (r == null) return const [];
      return (await ref.watch(opsRepositoryProvider).invites(r)).orThrow;
    });

final FutureProviderFamily<List<AuditEntry>, String?> auditProvider =
    FutureProvider.autoDispose.family<List<AuditEntry>, String?>((
      ref,
      prefix,
    ) async {
      final r = _restaurant(ref);
      if (r == null) return const [];
      return (await ref
              .watch(opsRepositoryProvider)
              .audit(r, prefix: prefix, limit: 100))
          .orThrow;
    });

// ------------------------------------------------------------ actions

/// Back-office actions. Each returns a friendly error, or null on success.
class OpsController {
  new(this._ref);

  final Ref _ref;

  OpsRepository get _ops => _ref.read(opsRepositoryProvider);
  String? get _restaurant => _ref.read(workplaceProvider)?.restaurantId;

  Future<String?> addNote(String userId, String note) async {
    final r = _restaurant;
    if (r == null || note.trim().isEmpty) return 'Write a note first.';
    final res = await _ops.addNote(r, userId, note);
    _ref.invalidate(customerDetailProvider(userId));
    return res.failureOrNull?.message;
  }

  Future<String?> deleteNote(String userId, String noteId) async {
    final res = await _ops.deleteNote(noteId);
    _ref.invalidate(customerDetailProvider(userId));
    return res.failureOrNull?.message;
  }

  Future<String?> adjustPoints(
    String userId,
    String accountId,
    int points,
    String reason,
  ) async {
    if (points == 0) return 'Enter how many points.';
    final res = await _ref
        .read(loyaltyRepositoryProvider)
        .adjust(accountId, points, reason);
    _ref
      ..invalidate(customerDetailProvider(userId))
      ..invalidate(customersProvider);
    return res.failureOrNull?.message;
  }

  /// Refund (through Stripe) first, then reply, give points and close.
  Future<String?> resolveTicket(
    SupportTicket t, {
    required String reply,
    int refundCents = 0,
    int points = 0,
  }) async {
    if (reply.trim().isEmpty) {
      return 'Write a reply so the guest knows what happened.';
    }
    if (refundCents > t.refundableCents) {
      return 'You can refund up to ${Money(t.refundableCents).format()}.';
    }
    if (refundCents > 0 && t.orderId != null) {
      final refund = await _ref
          .read(merchantRepositoryProvider)
          .act(
            t.orderId!,
            MerchantAction.refund,
            reason: 'Support: ${t.typeLabel}',
            amountCents: refundCents,
          );
      if (refund.failureOrNull case final f?) return f.message;
    }
    final res = await _ops.resolveTicket(t.id, reply: reply, points: points);
    _ref.invalidate(ticketsProvider);
    return res.failureOrNull?.message;
  }

  Future<String?> escalate(String ticketId, String note) async {
    final res = await _ops.escalateTicket(ticketId, note);
    _ref.invalidate(ticketsProvider);
    return res.failureOrNull?.message;
  }

  Future<String?> invite(
    String email,
    MemberRole role,
    List<String>? locationIds,
  ) async {
    final r = _restaurant;
    if (r == null) return 'Pick a restaurant first.';
    final res = await _ops.invite(
      r,
      email: email,
      role: role,
      locationIds: locationIds,
    );
    _ref.invalidate(invitesProvider);
    return res.failureOrNull?.message;
  }

  Future<String?> revokeInvite(String id) async {
    final res = await _ops.revokeInvite(id);
    _ref.invalidate(invitesProvider);
    return res.failureOrNull?.message;
  }

  Future<String?> updateMember(
    StaffMember m, {
    required MemberRole role,
    required bool active,
    List<String>? locationIds,
  }) async {
    final res = await _ops.updateMember(
      m.memberId,
      role: role,
      active: active,
      locationIds: locationIds,
    );
    _ref.invalidate(staffProvider);
    return res.failureOrNull?.message;
  }

  Future<String?> setPin(String memberId, String pin) async {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) return 'Use a 4-digit PIN.';
    final res = await _ops.setMemberPin(memberId, pin);
    _ref.invalidate(staffProvider);
    return res.failureOrNull?.message;
  }

  Future<(String?, String?)> exportCustomers() async {
    final r = _restaurant;
    if (r == null) return (null, 'Pick a restaurant first.');
    final res = await _ops.customers(r, limit: 10000);
    return switch (res.valueOrNull) {
      final rows? => (customersCsv(rows), null),
      null => (null, res.failureOrNull?.message),
    };
  }

  Future<(String?, String?)> exportOrders() async {
    final r = _restaurant;
    if (r == null) return (null, 'Pick a restaurant first.');
    final q = _ref.read(reportRangeProvider);
    final range = rangeFor(q.preset, _ref.read(clockProvider)());
    final res = await _ops.reportOrders(
      r,
      from: range.from,
      to: range.to,
      locationId: q.locationId,
    );
    return switch (res.valueOrNull) {
      final rows? => (ordersCsv(rows), null),
      null => (null, res.failureOrNull?.message),
    };
  }
}

final opsControllerProvider = Provider<OpsController>(OpsController.new);
