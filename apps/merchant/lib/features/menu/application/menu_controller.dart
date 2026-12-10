import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show StreamProviderFamily;
import 'package:image/image.dart' as img;
import 'package:merchant/app/session.dart';
import 'package:merchant/features/menu/domain/menu_csv.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';

/// Realtime: emits whenever this restaurant's menu changes anywhere.
final StreamProviderFamily<void, String> menuChangesProvider = StreamProvider
    .autoDispose
    .family<void, String>(
      (ref, restaurantId) =>
          ref.watch(merchantRepositoryProvider).menuChanges(restaurantId),
    );

/// The editable menu (inactive/hidden kept), refreshed on every change.
final FutureProvider<List<Menu>> merchantMenusProvider =
    FutureProvider.autoDispose<List<Menu>>((ref) async {
      final place = ref.watch(workplaceProvider);
      if (place == null) return const [];
      ref.listen(
        menuChangesProvider(place.restaurantId),
        (_, _) => ref.invalidateSelf(),
      );
      return (await ref
              .watch(merchantRepositoryProvider)
              .menus(place.restaurantId, place.locationId))
          .orThrow;
    });

final FutureProvider<List<ModifierGroup>> modifierGroupsProvider =
    FutureProvider.autoDispose<List<ModifierGroup>>((ref) async {
      final place = ref.watch(workplaceProvider);
      if (place == null) return const [];
      ref.listen(
        menuChangesProvider(place.restaurantId),
        (_, _) => ref.invalidateSelf(),
      );
      return (await ref
              .watch(merchantRepositoryProvider)
              .modifierGroups(place.restaurantId))
          .orThrow;
    });

/// Center-crops to 4:3 and resizes to 1200×900 JPEG (PRD §5.4).
Uint8List cropItemPhoto(Uint8List bytes) {
  final src = img.decodeImage(bytes);
  if (src == null) throw const ValidationFailure("That file isn't a photo.");
  const targetRatio = 4 / 3;
  var w = src.width;
  var h = src.height;
  if (w / h > targetRatio) {
    w = (h * targetRatio).round();
  } else {
    h = (w / targetRatio).round();
  }
  final cropped = img.copyCrop(
    src,
    x: (src.width - w) ~/ 2,
    y: (src.height - h) ~/ 2,
    width: w,
    height: h,
  );
  final sized = w > 1200 ? img.copyResize(cropped, width: 1200) : cropped;
  return img.encodeJpg(sized, quality: 82);
}

/// Bulk price change for a set of items: percent (e.g. 5 = +5%) or a fixed
/// cents amount (e.g. -50). Never below zero; rounded to the cent.
Map<String, int> bulkPrices(
  List<MenuItem> items, {
  double? percent,
  int? deltaCents,
}) => {
  for (final i in items)
    i.id:
        (percent != null
                ? (i.basePriceCents * (1 + percent / 100)).round()
                : i.basePriceCents + (deltaCents ?? 0))
            .clamp(0, 1 << 30),
};

/// Menu writes. Each returns a friendly error, or null when saved.
/// RLS limits writes to managers; staff can only 86 items.
class MenuController {
  new(this._ref);

  final Ref _ref;

  MerchantRepository get _repo => _ref.read(merchantRepositoryProvider);
  WorkPlace? get _place => _ref.read(workplaceProvider);

  void _refresh() => _ref
    ..invalidate(merchantMenusProvider)
    ..invalidate(modifierGroupsProvider);

  Future<String?> _done(Future<Result<Object?>> f) async {
    final res = await f;
    _refresh();
    return res.failureOrNull?.message;
  }

  /// Insert (no id) or update; returns (id, error).
  Future<({String? id, String? error})> save(
    String table,
    Map<String, Object?> row,
  ) async {
    final p = _place;
    if (p == null) return (id: null, error: 'Pick a restaurant first.');
    final withOwner = switch (table) {
      'menus' ||
      'items' ||
      'modifier_groups' => {'restaurant_id': p.restaurantId, ...row},
      _ => row,
    };
    final res = await _repo.save(table, withOwner);
    _refresh();
    return (id: res.valueOrNull, error: res.failureOrNull?.message);
  }

  Future<String?> delete(String table, String id) =>
      _done(_repo.delete(table, id));

  Future<String?> reorder(String table, List<String> ids) =>
      _done(_repo.reorder(table, ids));

  /// 86 an item at this location until tomorrow 4 AM, indefinitely, or
  /// back on sale (null).
  Future<String?> setSoldOut(String itemId, SoldOutFor? duration) {
    final loc = _place?.locationId;
    if (loc == null) return Future.syncValue('Add a store location first.');
    return _done(_repo.setItemSoldOut(itemId, loc, soldOutUntil(duration)));
  }

  Future<String?> setModifierSoldOut(String modifierId, SoldOutFor? d) =>
      _done(_repo.setModifierSoldOut(modifierId, soldOutUntil(d)));

  Future<String?> setItemGroups(String itemId, List<String> groupIds) =>
      _done(_repo.setItemGroups(itemId, groupIds));

  Future<String?> saveOverride(String itemId, int? priceCents, bool hidden) {
    final loc = _place?.locationId;
    if (loc == null) return Future.syncValue('Add a store location first.');
    return _done(
      _repo.saveOverride(
        itemId: itemId,
        locationId: loc,
        priceCents: priceCents,
        hidden: hidden,
      ),
    );
  }

  Future<String?> saveSchedules(
    String menuId,
    List<({int weekday, String starts, String ends})> ranges,
  ) => _done(_repo.saveSchedules(menuId, ranges));

  /// Crops, uploads and attaches a photo; returns an error or null.
  Future<String?> uploadPhoto(String itemId, Uint8List bytes) async {
    final p = _place;
    if (p == null) return 'Pick a restaurant first.';
    final Uint8List jpeg;
    try {
      jpeg = await compute(cropItemPhoto, bytes);
    } on AppFailure catch (f) {
      return f.message;
    } on Object {
      return "We couldn't read that photo. Try a JPEG or PNG.";
    }
    final up = await _repo.uploadItemImage(p.restaurantId, itemId, jpeg);
    final path = up.valueOrNull;
    if (path == null) return up.failureOrNull?.message;
    return (await save('items', {'id': itemId, 'image_path': path})).error;
  }

  Future<({String? id, String? error})> duplicateItem(MenuItem item) async {
    final copy = await save('items', {
      'category_id': item.categoryId,
      'name': '${item.name} (copy)',
      'description': item.description,
      'image_path': item.imagePath,
      'base_price_cents': item.basePriceCents,
      'calories': item.calories,
      'calories_max': item.caloriesMax,
      'allergens': item.allergens,
      'dietary': item.dietary,
      'badges': item.badges,
      'modes': [for (final m in item.modes) m.name],
      'position': item.position + 1,
      'active': false,
    });
    if (copy.id != null && item.modifierGroups.isNotEmpty) {
      await setItemGroups(copy.id!, [
        for (final g in item.modifierGroups) g.id,
      ]);
    }
    return copy;
  }

  Future<String?> bulkPrice(
    List<MenuItem> items, {
    double? percent,
    int? deltaCents,
  }) async {
    final prices = bulkPrices(items, percent: percent, deltaCents: deltaCents);
    for (final e in prices.entries) {
      final r = await _repo.save('items', {
        'id': e.key,
        'base_price_cents': e.value,
      });
      if (r.failureOrNull case final f?) {
        _refresh();
        return f.message;
      }
    }
    _refresh();
    return null;
  }

  /// Creates/updates menus, categories and items matched by name.
  /// Returns how many items were added and updated, or an error.
  Future<({int added, int updated, String? error})> importCsv(
    List<MenuCsvRow> rows,
  ) async {
    final p = _place;
    if (p == null) return (added: 0, updated: 0, error: 'Pick a restaurant.');
    final current = await _repo.menus(p.restaurantId, p.locationId);
    final menus = current.valueOrNull;
    if (menus == null) {
      return (added: 0, updated: 0, error: current.failureOrNull?.message);
    }
    String key(String s) => s.trim().toLowerCase();
    final menuIds = {for (final m in menus) key(m.name): m.id};
    final catIds = {
      for (final m in menus)
        for (final c in m.categories) '${key(m.name)}/${key(c.name)}': c.id,
    };
    final itemIds = {
      for (final m in menus)
        for (final c in m.categories)
          for (final i in c.items)
            '${key(m.name)}/${key(c.name)}/${key(i.name)}': i.id,
    };
    var added = 0;
    var updated = 0;
    for (final r in rows) {
      final mk = key(r.menu);
      var menuId = menuIds[mk];
      if (menuId == null) {
        final res = await _repo.save('menus', {
          'restaurant_id': p.restaurantId,
          'name': r.menu,
          'position': menuIds.length,
        });
        menuId = res.valueOrNull;
        if (menuId == null) return _fail(res, added, updated);
        menuIds[mk] = menuId;
      }
      final ck = '$mk/${key(r.category)}';
      var catId = catIds[ck];
      if (catId == null) {
        final res = await _repo.save('categories', {
          'menu_id': menuId,
          'name': r.category,
          'position': catIds.length,
        });
        catId = res.valueOrNull;
        if (catId == null) return _fail(res, added, updated);
        catIds[ck] = catId;
      }
      final ik = '$ck/${key(r.item)}';
      final existing = itemIds[ik];
      final res = await _repo.save('items', {
        'id': ?existing,
        'restaurant_id': p.restaurantId,
        'category_id': catId,
        'name': r.item,
        'description': r.description,
        'base_price_cents': r.priceCents,
        'calories': r.calories,
        'allergens': r.allergens,
        'dietary': r.dietary,
        'badges': r.badges,
        'active': r.active,
      });
      if (res.failureOrNull != null) return _fail(res, added, updated);
      if (existing == null) {
        itemIds[ik] = res.valueOrNull!;
        added++;
      } else {
        updated++;
      }
    }
    _refresh();
    return (added: added, updated: updated, error: null);
  }

  ({int added, int updated, String? error}) _fail(
    Result<Object?> res,
    int added,
    int updated,
  ) {
    _refresh();
    return (added: added, updated: updated, error: res.failureOrNull?.message);
  }
}

enum SoldOutFor { today, indefinitely }

/// "Until tomorrow" = 4 AM tomorrow (after close); indefinitely = far future.
DateTime? soldOutUntil(SoldOutFor? d, {DateTime? now}) {
  final at = now ?? DateTime.now();
  return switch (d) {
    null => null,
    SoldOutFor.today => DateTime(at.year, at.month, at.day + 1, 4),
    SoldOutFor.indefinitely => soldOutIndefinitely,
  };
}

final menuControllerProvider = Provider<MenuController>(MenuController.new);
