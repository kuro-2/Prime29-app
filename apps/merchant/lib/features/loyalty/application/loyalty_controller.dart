import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/loyalty/domain/loyalty_drafts.dart';
import 'package:prime29_data/prime29_data.dart';

/// Everything the Loyalty screen edits.
class LoyaltyConfig {
  const new({
    required this.program,
    this.tiers = const [],
    this.rewards = const [],
    this.events = const [],
  });

  final ProgramDraft program;
  final List<TierDraft> tiers;
  final List<RewardDraft> rewards;
  final List<BonusEventDraft> events;
}

/// Null when the restaurant has no program yet.
final FutureProvider<LoyaltyConfig?> loyaltyConfigProvider =
    FutureProvider.autoDispose<LoyaltyConfig?>((ref) async {
      final restaurant = ref.watch(workplaceProvider)?.restaurantId;
      if (restaurant == null) return null;
      final repo = ref.watch(merchantRepositoryProvider);
      final programs = await repo.rows(
        'loyalty_programs',
        column: 'restaurant_id',
        equals: restaurant,
      );
      if (programs.failureOrNull case final f?) throw f;
      final rows = programs.valueOrNull!;
      if (rows.isEmpty) return null;
      final program = ProgramDraft.fromRow(rows.single);
      final (tiers, rewards, events) = await (
        repo.rows(
          'loyalty_tiers',
          column: 'program_id',
          equals: program.id!,
          orderBy: 'threshold_points',
        ),
        repo.rows(
          'rewards',
          column: 'program_id',
          equals: program.id!,
          orderBy: 'points_cost',
        ),
        repo.rows(
          'loyalty_bonus_events',
          column: 'program_id',
          equals: program.id!,
          orderBy: 'starts_at',
        ),
      ).wait;
      for (final r in [tiers, rewards, events]) {
        if (r.failureOrNull case final f?) throw f;
      }
      return LoyaltyConfig(
        program: program,
        tiers: [for (final r in tiers.valueOrNull!) TierDraft.fromRow(r)],
        rewards: [for (final r in rewards.valueOrNull!) RewardDraft.fromRow(r)],
        events: [
          for (final r in events.valueOrNull!) BonusEventDraft.fromRow(r),
        ],
      );
    });

final FutureProvider<LoyaltyLiability?> liabilityProvider =
    FutureProvider.autoDispose<LoyaltyLiability?>((ref) async {
      final restaurant = ref.watch(workplaceProvider)?.restaurantId;
      if (restaurant == null) return null;
      final res = await ref
          .watch(loyaltyRepositoryProvider)
          .liability(restaurant);
      if (res.failureOrNull case final f?) throw f;
      return res.valueOrNull;
    });

final FutureProviderFamily<List<LoyaltyMember>, String> membersProvider =
    FutureProvider.autoDispose.family<List<LoyaltyMember>, String>((
      ref,
      search,
    ) async {
      final restaurant = ref.watch(workplaceProvider)?.restaurantId;
      if (restaurant == null) return const [];
      final res = await ref
          .watch(loyaltyRepositoryProvider)
          .members(restaurant, search: search);
      if (res.failureOrNull case final f?) throw f;
      return res.valueOrNull!;
    });

/// Menu items for "free item" rewards and item bonus events.
final FutureProvider<List<({String id, String name})>> loyaltyItemsProvider =
    FutureProvider.autoDispose<List<({String id, String name})>>((ref) async {
      final restaurant = ref.watch(workplaceProvider)?.restaurantId;
      if (restaurant == null) return const [];
      final res = await ref
          .watch(merchantRepositoryProvider)
          .rows(
            'items',
            column: 'restaurant_id',
            equals: restaurant,
            orderBy: 'name',
          );
      return [
        for (final r in res.valueOrNull ?? const <Map<String, dynamic>>[])
          if (r['active'] == true)
            (id: r['id'] as String, name: r['name'] as String),
      ];
    });

class LoyaltyController {
  new(this._ref);

  final Ref _ref;

  MerchantRepository get _repo => _ref.read(merchantRepositoryProvider);
  String? get _restaurant => _ref.read(workplaceProvider)?.restaurantId;

  void _refresh() => _ref
    ..invalidate(loyaltyConfigProvider)
    ..invalidate(liabilityProvider);

  Future<String?> applyTemplate(String template) async {
    final r = _restaurant;
    if (r == null) return 'Pick a restaurant first.';
    final res = await _ref
        .read(loyaltyRepositoryProvider)
        .applyTemplate(r, template);
    _refresh();
    return res.failureOrNull?.message;
  }

  Future<String?> saveProgram(ProgramDraft p) async {
    final r = _restaurant;
    if (r == null) return 'Pick a restaurant first.';
    if (p.problem case final problem?) return problem;
    final res = await _repo.save('loyalty_programs', p.toRow(r));
    _refresh();
    return res.failureOrNull?.message;
  }

  Future<String?> saveTier(String programId, TierDraft t) async {
    if (t.problem case final problem?) return problem;
    final res = await _repo.save('loyalty_tiers', t.toRow(programId));
    _refresh();
    return res.failureOrNull?.message;
  }

  Future<String?> deleteTier(String id) async {
    final res = await _repo.delete('loyalty_tiers', id);
    _refresh();
    return res.failureOrNull?.message;
  }

  Future<String?> saveReward(String programId, RewardDraft r) async {
    if (r.problem case final problem?) return problem;
    final res = await _repo.save('rewards', r.toRow(programId));
    _refresh();
    return res.failureOrNull?.message;
  }

  Future<String?> saveEvent(String programId, BonusEventDraft e) async {
    if (e.problem case final problem?) return problem;
    final res = await _repo.save('loyalty_bonus_events', e.toRow(programId));
    _refresh();
    return res.failureOrNull?.message;
  }

  Future<String?> deleteEvent(String id) async {
    final res = await _repo.delete('loyalty_bonus_events', id);
    _refresh();
    return res.failureOrNull?.message;
  }

  /// Returns an error, or null after the adjustment.
  Future<String?> adjust(String accountId, int points, String reason) async {
    final res = await _ref
        .read(loyaltyRepositoryProvider)
        .adjust(accountId, points, reason);
    _ref
      ..invalidate(membersProvider)
      ..invalidate(liabilityProvider);
    return res.failureOrNull?.message;
  }

  Future<String?> clearFlag(String accountId) async {
    final res = await _ref.read(loyaltyRepositoryProvider).clearFlag(accountId);
    _ref.invalidate(membersProvider);
    return res.failureOrNull?.message;
  }
}

final loyaltyControllerProvider = Provider<LoyaltyController>(
  LoyaltyController.new,
);
