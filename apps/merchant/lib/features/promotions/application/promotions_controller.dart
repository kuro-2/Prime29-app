import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/promotions/domain/promotion_draft.dart';
import 'package:prime29_data/prime29_data.dart';

/// A promotion with its performance (all time).
typedef PromoWithStats = ({PromotionDraft promo, PromotionStats stats});

const _noStats = PromotionStats(
  redemptions: 0,
  discountCents: 0,
  revenueCents: 0,
);

final FutureProvider<List<PromoWithStats>> promotionsProvider =
    FutureProvider.autoDispose<List<PromoWithStats>>((ref) async {
      final restaurant = ref.watch(workplaceProvider)?.restaurantId;
      if (restaurant == null) return const [];
      final repo = ref.watch(merchantRepositoryProvider);
      final (rows, stats) = await (
        repo.rows(
          'promotions',
          column: 'restaurant_id',
          equals: restaurant,
          orderBy: 'created_at',
        ),
        repo.promotionStats(restaurant),
      ).wait;
      if (rows.failureOrNull case final f?) throw f;
      final byId = stats.valueOrNull ?? const {};
      return [
        for (final r in rows.valueOrNull!.reversed)
          (promo: PromotionDraft.fromRow(r), stats: byId[r['id']] ?? _noStats),
      ];
    });

class PromotionsController {
  new(this._ref);

  final Ref _ref;

  MerchantRepository get _repo => _ref.read(merchantRepositoryProvider);

  /// Saves (validating first); returns a friendly error or null.
  Future<String?> save(PromotionDraft p) async {
    final restaurant = _ref.read(workplaceProvider)?.restaurantId;
    if (restaurant == null) return 'Pick a restaurant first.';
    if (p.problem case final problem?) return problem;
    final res = await _repo.save('promotions', p.toRow(restaurant));
    _ref.invalidate(promotionsProvider);
    final f = res.failureOrNull;
    if (f == null) return null;
    // Unique (restaurant, code) index.
    if (f.message == alreadyExistsMessage) {
      return 'Another offer already uses that code.';
    }
    return f.message;
  }

  Future<String?> setActive(PromotionDraft p, {required bool active}) =>
      save(p.copyWith(active: active));

  Future<String?> delete(String id) async {
    final res = await _repo.delete('promotions', id);
    _ref.invalidate(promotionsProvider);
    return res.failureOrNull?.message;
  }
}

final promotionsControllerProvider = Provider<PromotionsController>(
  PromotionsController.new,
);
