import 'package:customer/app/providers.dart';
import 'package:customer/app/router.dart';
import 'package:customer/features/location/application/fulfillment_controller.dart';
import 'package:customer/features/search/application/search_controller.dart';
import 'package:customer/features/search/presentation/filters_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Restaurants, dishes and cuisines (typo-tolerant), recent searches and
/// filters (PRD §4.3).
class SearchScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _run(String q) {
    _controller.value = TextEditingValue(
      text: q,
      selection: TextSelection.collapsed(offset: q.length),
    );
    ref.read(searchQueryProvider.notifier).set(q);
    ref.read(recentSearchesProvider.notifier).add(q);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final c = context.tokens;
    final pad = s.screenPadding(MediaQuery.sizeOf(context).width);
    final query = ref.watch(searchQueryProvider);
    final filters = ref.watch(searchFilterStateProvider);
    final recent = ref.watch(recentSearchesProvider);
    final results = ref.watch(searchResultsProvider);
    final mode = ref.watch(fulfillmentProvider).mode;
    final now = ref.watch(clockProvider)();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad, s.s4, pad, 0),
              sliver: SliverList.list(
                children: [
                  Text('Search', style: context.text.displayS),
                  SizedBox(height: s.s3),
                  Row(
                    children: [
                      Expanded(
                        child: SearchField(
                          hint: 'Restaurants, dishes, cuisines',
                          controller: _controller,
                          onChanged: ref.read(searchQueryProvider.notifier).set,
                          onSubmitted: _run,
                        ),
                      ),
                      SizedBox(width: s.s2),
                      Badge(
                        isLabelVisible: !filters.isEmpty,
                        label: Text('${filters.count}'),
                        child: Prime29IconButton(
                          icon: Prime29Icons.filter,
                          semanticLabel: filters.isEmpty
                              ? 'Filters'
                              : 'Filters, ${filters.count} on',
                          onPressed: () => showFiltersSheet(context),
                        ),
                      ),
                    ],
                  ),
                  if (query.trim().isEmpty && recent.isNotEmpty) ...[
                    SizedBox(height: s.s4),
                    SectionHeader(
                      title: 'Recent',
                      actionLabel: 'Clear',
                      onAction: ref.read(recentSearchesProvider.notifier).clear,
                    ),
                    Wrap(
                      spacing: s.s2,
                      runSpacing: s.s2,
                      children: [
                        for (final r in recent)
                          Prime29Chip(
                            label: r,
                            icon: Prime29Icons.clock,
                            selected: false,
                            onSelected: (_) => _run(r),
                          ),
                      ],
                    ),
                  ],
                  SizedBox(height: s.s4),
                ],
              ),
            ),
            ...switch (results) {
              AsyncData(:final value) when value.isEmpty => [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Prime29Icons.search,
                    title: query.trim().isEmpty
                        ? 'Nothing matches these filters'
                        : 'No results for "${query.trim()}"',
                    message:
                        'Try another spelling, fewer filters or a '
                        'different address.',
                    actionLabel: filters.isEmpty ? null : 'Clear filters',
                    onAction: filters.isEmpty
                        ? null
                        : ref.read(searchFilterStateProvider.notifier).clear,
                  ),
                ),
              ],
              AsyncData(:final value) => [
                if (value.dishes.isNotEmpty) ...[
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: pad),
                    sliver: const SliverToBoxAdapter(
                      child: SectionHeader(title: 'Dishes'),
                    ),
                  ),
                  SliverList.builder(
                    itemCount: value.dishes.length,
                    itemBuilder: (context, i) {
                      final d = value.dishes[i];
                      final l = d.listing!;
                      return ListTile(
                        contentPadding: EdgeInsets.symmetric(horizontal: pad),
                        leading: Icon(Prime29Icons.food, color: c.tomato),
                        title: Text(d.hit.name),
                        subtitle: Text(
                          '${l.restaurant.name} · '
                          '${UsFormat.eta(l.spot.etaMin, l.spot.etaMax)}',
                        ),
                        trailing: const Icon(Prime29Icons.chevronRight),
                        onTap: () {
                          ref.read(recentSearchesProvider.notifier).add(query);
                          RestaurantRoute(
                            slug: l.restaurant.slug,
                            item: d.hit.itemId,
                          ).push<void>(context).ignore();
                        },
                      );
                    },
                  ),
                ],
                if (value.restaurants.isNotEmpty)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(pad, s.s4, pad, 0),
                    sliver: SliverToBoxAdapter(
                      child: SectionHeader(
                        title: query.trim().isEmpty
                            ? 'All nearby'
                            : 'Restaurants',
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(pad, 0, pad, s.s16),
                  sliver: SliverList.separated(
                    itemCount: value.restaurants.length,
                    separatorBuilder: (_, _) => SizedBox(height: s.section),
                    itemBuilder: (context, i) {
                      final l = value.restaurants[i];
                      return RestaurantCard(
                        name: l.restaurant.name,
                        meta: l.meta(mode),
                        coverUrl: mediaUrl(l.restaurant.coverUrl, width: 800),
                        logoUrl: mediaUrl(l.restaurant.logoUrl, width: 120),
                        offer: l.offerLabel,
                        rating: l.rating?.toStringAsFixed(1),
                        closedLabel: l.closedLabel(now),
                        onTap: () {
                          ref.read(recentSearchesProvider.notifier).add(query);
                          RestaurantRoute(slug: l.restaurant.slug)
                              .push<void>(context)
                              .ignore();
                        },
                      );
                    },
                  ),
                ),
              ],
              AsyncError(:final error) => [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Prime29Icons.warning,
                    title: 'Search is having a moment',
                    message: error is AppFailure
                        ? error.message
                        : 'Please try again.',
                    actionLabel: 'Try again',
                    onAction: () => ref.invalidate(searchResultsProvider),
                  ),
                ),
              ],
              _ => [const SliverToBoxAdapter(child: LinearProgressIndicator())],
            },
          ],
        ),
      ),
    );
  }
}
