import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/features/menu/domain/menu_csv.dart';
import 'package:merchant/features/menu/presentation/section_editors.dart';
import 'package:merchant/features/settings/application/settings_controller.dart';
import 'package:merchant/features/settings/domain/zone_geometry.dart';
import 'package:merchant/features/settings/presentation/settings_pages.dart';
import 'package:merchant/features/settings/presentation/zone_map.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

const providerLabels = {
  'in_house': 'Your drivers',
  'doordash': 'DoorDash Drive',
  'uber': 'Uber Direct',
};

/// Delivery zones: list with on/off, fee, minimum and courier.
class ZonesSettings extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final settings = ref.watch(storeSettingsProvider).value;
    final zones = ref.watch(zonesProvider);
    final store = settings == null
        ? null
        : (
            (settings['lat'] as num).toDouble(),
            (settings['lng'] as num).toDouble(),
          );

    void open(DeliveryZoneRow? zone) {
      if (store == null) return;
      unawaited(
        SettingsPage.push(
          context,
          zone == null ? 'New zone' : zone.name,
          ZoneEditor(
            store: store,
            zone: zone,
            others: [
              for (final z in zones.value ?? const <DeliveryZoneRow>[])
                if (z.id != zone?.id) z.points,
            ],
          ),
        ),
      );
    }

    return switch (zones) {
      AsyncData(value: final list) => ListView(
        padding: EdgeInsets.all(s.s5),
        children: [
          if (settings?['accepts_delivery'] == false)
            const InfoBanner(
              tone: Tone.warning,
              message:
                  'Delivery is turned off for this store. Turn it on in '
                  'Ordering.',
            ),
          SectionHeader(
            title: 'Delivery zones',
            subtitle:
                'Guests outside every active zone can still order pickup.',
            actionLabel: store == null ? null : 'Add zone',
            onAction: () => open(null),
          ),
          if (list.isEmpty)
            EmptyState(
              title: 'No delivery zones yet',
              message: 'Draw where you deliver, or set a radius in miles.',
              icon: Prime29Icons.delivery,
              actionLabel: store == null ? null : 'Add a zone',
              onAction: () => open(null),
            ),
          for (final z in list)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Prime29Icons.location),
              title: Text(z.name),
              subtitle: Text(
                [
                  '${Money(z.feeCents).format()} fee',
                  if (z.minOrderCents > 0)
                    '${Money(z.minOrderCents).format()} min',
                  if (z.extraMinutes > 0) '+${z.extraMinutes} min',
                  providerLabels[z.provider] ?? z.provider,
                ].join(' · '),
              ),
              trailing: Switch.adaptive(
                value: z.active,
                onChanged: (v) async {
                  final err = await ref
                      .read(settingsControllerProvider)
                      .setZoneActive(z.id, active: v);
                  if (context.mounted) reportError(context, err);
                },
              ),
              onTap: () => open(z),
            ),
        ],
      ),
      AsyncError() => EmptyState(
        title: "We couldn't load your zones",
        message: 'Check your connection and try again.',
        icon: Prime29Icons.warning,
        actionLabel: 'Try again',
        onAction: () => ref.invalidate(zonesProvider),
      ),
      _ => const Center(child: CircularProgressIndicator.adaptive()),
    };
  }
}

/// Draw a zone (or set a radius) with its fee, minimum, extra time and
/// courier service.
class ZoneEditor extends ConsumerStatefulWidget {
  const new({
    required this.store,
    this.zone,
    this.others = const [],
    super.key,
  });

  final LatLngPoint store;
  final DeliveryZoneRow? zone;
  final List<List<LatLngPoint>> others;

  @override
  ConsumerState<ZoneEditor> createState() => _ZoneEditorState();
}

class _ZoneEditorState extends ConsumerState<ZoneEditor> {
  // Existing zones are edited as polygons (radius zones are stored as
  // polygons too); new zones start as a 3-mile radius.
  late ZoneMode _mode = widget.zone == null
      ? ZoneMode.radius
      : ZoneMode.polygon;
  double _miles = 3;
  late List<LatLngPoint> _points = openRing(widget.zone?.points ?? const []);
  late final _name = TextEditingController(text: widget.zone?.name ?? 'Zone');
  late final _fee = TextEditingController(
    text: centsText(widget.zone?.feeCents ?? 299),
  );
  late final _min = TextEditingController(
    text: centsText(widget.zone?.minOrderCents ?? 0),
  );
  late int _extra = widget.zone?.extraMinutes ?? 0;
  late String _provider = widget.zone?.provider ?? 'in_house';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _fee.dispose();
    _min.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final fee = parsePriceCents(_fee.text);
    final min = parsePriceCents(_min.text);
    if (fee == null || min == null) {
      setState(() => _error = r'Enter amounts like 2.99 (no $ needed).');
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final err = await ref.read(settingsControllerProvider).saveZone((
      id: widget.zone?.id,
      name: _name.text.trim().isEmpty ? 'Zone' : _name.text.trim(),
      isRadius: _mode == ZoneMode.radius,
      miles: _miles,
      points: _points,
      feeCents: fee,
      minOrderCents: min,
      extraMinutes: _extra,
      provider: _provider,
    ));
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = err;
    });
    if (err == null) {
      reportError(context, null, ok: 'Zone saved');
      Navigator.of(context).pop();
    }
  }

  Future<void> _delete() async {
    final id = widget.zone?.id;
    if (id == null) return;
    if (!await confirmDelete(
      context,
      'Delete this zone?',
      'Guests in this area will no longer get delivery from it.',
    )) {
      return;
    }
    final err = await ref.read(settingsControllerProvider).deleteZone(id);
    if (!mounted) return;
    reportError(context, err, ok: 'Zone deleted');
    if (err == null) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final t = context.text;
    final polygonHint = _mode == ZoneMode.polygon
        ? (_points.length < 3
              ? 'Tap the map to add corners (${_points.length} so far).'
              : '${_points.length} corners · '
                    '${areaSquareMiles(_points).toStringAsFixed(1)} sq mi. '
                    'Drag a corner to move it.')
        : null;
    final wide = MediaQuery.sizeOf(context).width >= s.expandedBreakpoint;

    final map = ZoneMapEditor(
      mode: _mode,
      onModeChanged: (m) => setState(() {
        _mode = m;
        // Start a drawing from the current circle so it isn't empty.
        if (m == ZoneMode.polygon && _points.length < 3) {
          _points = circlePoints(widget.store, _miles, segments: 8);
        }
      }),
      radiusMiles: _miles,
      onRadiusChanged: (v) => setState(() => _miles = v),
      mapBuilder: (_) => ZoneMap(
        store: widget.store,
        mode: _mode,
        miles: _miles,
        points: _points,
        others: widget.others,
        onPointsChanged: (p) => setState(() => _points = p),
      ),
      footer: polygonHint == null
          ? null
          : Row(
              children: [
                Expanded(child: Text(polygonHint, style: t.bodyS)),
                if (_points.isNotEmpty)
                  QuietButton(
                    label: 'Undo corner',
                    onPressed: () => setState(
                      () => _points = _points.sublist(0, _points.length - 1),
                    ),
                  ),
                if (_points.isNotEmpty)
                  QuietButton(
                    label: 'Clear',
                    onPressed: () => setState(() => _points = const []),
                  ),
              ],
            ),
    );

    final form = [
      Prime29TextField(label: 'Zone name', controller: _name),
      Row(
        children: [
          Expanded(
            child: Prime29TextField(
              label: 'Delivery fee',
              prefix: const Text(r'$'),
              controller: _fee,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
          ),
          SizedBox(width: s.s3),
          Expanded(
            child: Prime29TextField(
              label: 'Minimum order',
              prefix: const Text(r'$'),
              controller: _min,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
          ),
        ],
      ),
      Row(
        children: [
          Expanded(child: Text('Extra delivery time (min)', style: t.bodyL)),
          QuantityStepper(
            value: _extra ~/ 5,
            max: 12,
            onChanged: (v) => setState(() => _extra = v * 5),
          ),
          SizedBox(width: s.s2),
          Text('$_extra', style: t.label),
        ],
      ),
      SectionHeader(
        title: 'Who delivers',
        subtitle: _provider == 'in_house'
            ? 'Your own drivers. Mark orders "Out for delivery" on the board.'
            : 'A courier is requested when you accept the order. '
                  'Guests see the driver live.',
      ),
      for (final entry in providerLabels.entries)
        RadioRow(
          label: entry.value,
          selected: _provider == entry.key,
          enabled: entry.key != 'uber',
          subtitle: entry.key == 'uber' ? 'Coming soon' : null,
          onTap: () => setState(() => _provider = entry.key),
        ),
      if (_error != null)
        Padding(
          padding: EdgeInsets.only(top: s.s3),
          child: InfoBanner(message: _error!, tone: Tone.error),
        ),
      if (widget.zone != null) ...[
        SizedBox(height: s.s4),
        DestructiveButton(label: 'Delete zone', onPressed: _delete),
      ],
    ];

    return EditorFrame(
      saving: _saving,
      onSave: _save,
      children: wide
          ? [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: SizedBox(height: s.s16 * 7, child: map),
                  ),
                  SizedBox(width: s.s5),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: form,
                    ),
                  ),
                ],
              ),
            ]
          : [SizedBox(height: s.s16 * 6, child: map), ...form],
    );
  }
}
