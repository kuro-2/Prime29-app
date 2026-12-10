import 'package:customer/features/search/application/search_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Cuisine, rating, delivery fee, ETA, price level, dietary, offers, open
/// now (PRD §4.3).
Future<void> showFiltersSheet(BuildContext context) => showPrime29Sheet<void>(
  context,
  expand: true,
  builder: (_) => const _FiltersSheet(),
);

class _FiltersSheet extends ConsumerWidget {
  const new();

  static const _cuisines = [
    'Pizza',
    'Burgers',
    'Mexican',
    'Italian',
    'American',
  ];
  static const _dietary = [
    ('vegetarian', 'Vegetarian'),
    ('vegan', 'Vegan'),
    ('gluten_free', 'Gluten-free'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(searchFilterStateProvider);
    final set = ref.read(searchFilterStateProvider.notifier).set;
    final s = context.space;

    Widget chips<T>(
      List<(T, String)> options,
      bool Function(T) isOn,
      void Function(T, bool) onChange,
    ) => Wrap(
      spacing: s.s2,
      runSpacing: s.s2,
      children: [
        for (final (value, label) in options)
          Prime29Chip(
            label: label,
            selected: isOn(value),
            onSelected: (on) => onChange(value, on),
          ),
      ],
    );

    Set<E> toggled<E>(Set<E> base, E v, bool on) =>
        on ? {...base, v} : ({...base}..remove(v));

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(s.s5, s.s5, s.s3, 0),
          child: Row(
            children: [
              Expanded(child: Text('Filters', style: context.text.titleL)),
              QuietButton(
                label: 'Reset',
                onPressed: ref.read(searchFilterStateProvider.notifier).clear,
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.all(s.s5),
            children: [
              const SectionHeader(title: 'Cuisine'),
              chips<String>(
                [for (final c in _cuisines) (c.toLowerCase(), c)],
                f.cuisines.contains,
                (v, on) =>
                    set(f.copyWith(cuisines: toggled(f.cuisines, v, on))),
              ),
              SizedBox(height: s.s6),
              const SectionHeader(title: 'Price'),
              chips<int>(
                [for (var i = 1; i <= 4; i++) (i, r'$' * i)],
                f.priceLevels.contains,
                (v, on) =>
                    set(f.copyWith(priceLevels: toggled(f.priceLevels, v, on))),
              ),
              SizedBox(height: s.s6),
              const SectionHeader(title: 'Rating'),
              chips<double>(
                const [(4.0, '4.0+'), (4.5, '4.5+')],
                (v) => f.minRating == v,
                (v, on) => set(f.copyWith(minRating: () => on ? v : null)),
              ),
              SizedBox(height: s.s6),
              const SectionHeader(title: 'Delivery fee'),
              chips<int>(
                const [
                  (0, 'Free'),
                  (199, r'Up to $1.99'),
                  (399, r'Up to $3.99'),
                ],
                (v) => f.maxDeliveryFeeCents == v,
                (v, on) =>
                    set(f.copyWith(maxDeliveryFeeCents: () => on ? v : null)),
              ),
              SizedBox(height: s.s6),
              const SectionHeader(title: 'Ready in'),
              chips<int>(
                const [(30, 'Under 30 min'), (45, 'Under 45 min')],
                (v) => f.maxEtaMinutes == v,
                (v, on) => set(f.copyWith(maxEtaMinutes: () => on ? v : null)),
              ),
              SizedBox(height: s.s6),
              const SectionHeader(title: 'Dietary'),
              chips<String>(
                _dietary,
                f.dietary.contains,
                (v, on) => set(f.copyWith(dietary: toggled(f.dietary, v, on))),
              ),
              SizedBox(height: s.s6),
              ToggleRow(
                label: 'Offers',
                help: 'Only restaurants with a deal right now',
                value: f.offersOnly,
                onChanged: (v) => set(f.copyWith(offersOnly: v)),
              ),
              ToggleRow(
                label: 'Open now',
                value: f.openNow,
                onChanged: (v) => set(f.copyWith(openNow: v)),
              ),
            ],
          ),
        ),
        StickyBottomBar(
          child: PrimaryButton(
            label: 'Show results',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }
}
