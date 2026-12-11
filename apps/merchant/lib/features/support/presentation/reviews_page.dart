import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/export.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/reports/application/ops_providers.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Ratings feed with filters (PRD §5.9). Public replies are v1.1.
class ReviewsPage extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends ConsumerState<ReviewsPage> {
  ReviewFilter _filter = (stars: null, onlyComments: false);

  static const _choices = <(String, List<int>?)>[
    ('All', null),
    ('5 stars', [5]),
    ('4 stars', [4]),
    ('3 stars or less', [1, 2, 3]),
  ];

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final now = ref.watch(clockProvider)();
    final summary = ref.watch(reviewSummaryProvider).value;
    return ListView(
      padding: EdgeInsets.all(s.s5),
      children: [
        if (summary != null && summary.count > 0) ...[
          Wrap(
            spacing: s.s3,
            runSpacing: s.s3,
            children: [
              MetricTile(
                label: 'Average, 90 days',
                value: '${summary.average?.toStringAsFixed(1) ?? '—'} stars',
              ),
              MetricTile(label: 'Ratings', value: '${summary.count}'),
              if (summary.thumbsShare case final share?)
                MetricTile(
                  label: 'Delivery thumbs up',
                  value: '${(share * 100).round()}%',
                ),
            ],
          ),
          SizedBox(height: s.s4),
          ChartCard(
            title: 'Stars',
            child: RankedBars(
              color: context.tokens.accent,
              entries: [
                for (final star in const [5, 4, 3, 2, 1])
                  (
                    star == 1 ? '1 star' : '$star stars',
                    summary.byStar[star] ?? 0,
                    '${summary.byStar[star] ?? 0}',
                  ),
              ],
            ),
          ),
          SizedBox(height: s.s4),
        ],
        Wrap(
          spacing: s.s2,
          runSpacing: s.s2,
          children: [
            for (final (label, stars) in _choices)
              Prime29Chip(
                label: label,
                selected: _filter.stars?.join() == stars?.join(),
                onSelected: (_) => setState(
                  () => _filter = (
                    stars: stars,
                    onlyComments: _filter.onlyComments,
                  ),
                ),
              ),
            Prime29Chip(
              label: 'With comments',
              selected: _filter.onlyComments,
              onSelected: (on) => setState(
                () => _filter = (stars: _filter.stars, onlyComments: on),
              ),
            ),
          ],
        ),
        SizedBox(height: s.s3),
        asyncBody(
          context,
          ref.watch(reviewsProvider(_filter)),
          onRetry: () => ref.invalidate(reviewsProvider),
          data: (list) => list.isEmpty
              ? const EmptyState(
                  title: 'No ratings here yet',
                  message: 'Guests rate their order after it arrives.',
                  icon: Prime29Icons.reviews,
                )
              : Column(
                  children: [
                    for (final r in list)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Semantics(
                          label: '${r.stars} stars',
                          excludeSemantics: true,
                          child: Text(
                            r.stars == 1 ? '1 star' : '${r.stars} stars',
                            style: context.text.titleM.copyWith(
                              color: r.stars <= 2
                                  ? context.tokens.chili
                                  : context.tokens.ink,
                            ),
                          ),
                        ),
                        title: Text(
                          r.comment?.trim().isNotEmpty ?? false
                              ? r.comment!.trim()
                              : 'No comment',
                        ),
                        subtitle: Text(
                          [
                            r.firstName ?? 'Guest',
                            if (r.shortCode case final c?) '#$c',
                            ?r.mode,
                            if (r.thumbUp == true) 'delivery 👍',
                            if (r.thumbUp == false) 'delivery 👎',
                            UsFormat.day(r.createdAt, now: now),
                          ].join(' · '),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
