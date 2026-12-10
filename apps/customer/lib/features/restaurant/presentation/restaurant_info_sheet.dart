import 'dart:async';

import 'package:customer/features/restaurant/application/restaurant_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// "More info": address, phone, hours, allergen policy (PRD §4.4).
Future<void> showRestaurantInfo(
  BuildContext context,
  RestaurantPageData data,
) => showPrime29Sheet<void>(
  context,
  builder: (context) {
    final s = context.space;
    final c = context.tokens;
    final loc = data.location;
    const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    String hours(int d) {
      final ranges = loc.openingHours.where((h) => h.weekday == d).toList()
        ..sort((a, b) => a.opens.compareTo(b.opens));
      if (ranges.isEmpty) return 'Closed';
      final day = DateTime(2030, 1, 6 + d); // 2030-01-06 is a Sunday
      return ranges
          .map((h) {
            final (o, cl) = openRanges([h], day).first;
            return '${UsFormat.time(o)} – ${UsFormat.time(cl)}';
          })
          .join(', ');
    }

    return ListView(
      shrinkWrap: true,
      padding: EdgeInsets.all(s.s5),
      children: [
        Text(data.restaurant.name, style: context.text.titleL),
        if (data.restaurant.description != null) ...[
          SizedBox(height: s.s2),
          Text(data.restaurant.description!, style: context.text.bodyM),
        ],
        SizedBox(height: s.s4),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Prime29Icons.location),
          title: Text(loc.line1),
          subtitle: Text('${loc.city}, ${loc.state} ${loc.zip}'),
        ),
        if (loc.phone != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Prime29Icons.phone),
            title: Text(loc.phone!),
          ),
        const SectionHeader(title: 'Hours'),
        for (var d = 0; d < 7; d++)
          Padding(
            padding: EdgeInsets.symmetric(vertical: s.s1),
            child: Row(
              children: [
                SizedBox(
                  width: s.s12,
                  child: Text(days[d], style: context.text.label),
                ),
                Expanded(child: Text(hours(d), style: context.text.bodyM)),
              ],
            ),
          ),
        SizedBox(height: s.s4),
        const SectionHeader(title: 'Allergens'),
        Text(
          'Menu items list the top 9 US allergens where the restaurant '
          'provides them. Food is prepared in a shared kitchen, so we '
          "can't guarantee any item is allergen-free. Add a note or call "
          'the restaurant if you have a severe allergy.',
          style: context.text.bodyS.copyWith(color: c.inkMuted),
        ),
      ],
    );
  },
);

/// Search inside this menu; tapping a result opens the item sheet.
Future<void> showMenuSearch(
  BuildContext context,
  RestaurantPageData data,
  Future<void> Function(MenuItem item, {String? heroTag}) open,
) => showPrime29Sheet<void>(
  context,
  expand: true,
  builder: (_) => _MenuSearch(data: data, open: open),
);

class _MenuSearch extends StatefulWidget {
  const new({required this.data, required this.open});

  final RestaurantPageData data;
  final Future<void> Function(MenuItem item, {String? heroTag}) open;

  @override
  State<_MenuSearch> createState() => _MenuSearchState();
}

class _MenuSearchState extends State<_MenuSearch> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final seen = <String>{};
    final items = [
      for (final section in widget.data.sections)
        for (final i in section.items)
          if (seen.add(i.id) &&
              (_q.isEmpty ||
                  i.name.toLowerCase().contains(_q) ||
                  (i.description ?? '').toLowerCase().contains(_q)))
            i,
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(s.s5, s.s5, s.s5, 0),
      child: Column(
        children: [
          SearchField(
            hint: 'Search ${widget.data.restaurant.name}',
            autofocus: true,
            onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
          ),
          SizedBox(height: s.s3),
          Expanded(
            child: items.isEmpty
                ? const EmptyState(
                    icon: Prime29Icons.search,
                    title: 'No matches',
                    message: 'Try a different word.',
                  )
                : ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final item = items[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(item.name),
                        subtitle: item.description == null
                            ? null
                            : Text(
                                item.description!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                        trailing: Text(Money(item.priceCents).format()),
                        onTap: () {
                          Navigator.of(context).pop();
                          unawaited(widget.open(item));
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
