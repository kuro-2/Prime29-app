import 'package:customer/features/discovery/application/discovery_providers.dart';
import 'package:customer/features/location/application/fulfillment_controller.dart';
import 'package:customer/features/location/presentation/welcome_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';
import 'package:uuid/uuid.dart';

/// Address picker: saved addresses, "Use my location", Places autocomplete
/// (or demo addresses in dev without a Maps key). True when one was chosen.
Future<bool> showAddressSheet(BuildContext context) async {
  final picked = await showPrime29Sheet<bool>(
    context,
    expand: true,
    builder: (_) => const _AddressSheet(),
  );
  return picked ?? false;
}

class _AddressSheet extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_AddressSheet> createState() => _AddressSheetState();
}

class _AddressSheetState extends ConsumerState<_AddressSheet> {
  final String _session = const Uuid().v4();
  bool _busy = false;
  String? _error;

  void _choose(ResolvedAddress a, {String? label}) {
    ref.read(fulfillmentProvider.notifier).setAddress(a, label: label);
    Navigator.of(context).pop(true);
  }

  Future<List<AddressSuggestion>> _suggest(String q) async {
    final places = ref.read(placesClientProvider);
    final current = ref.read(fulfillmentProvider).address;
    final result = await places.autocomplete(
      q,
      sessionToken: _session,
      biasLat: current?.lat,
      biasLng: current?.lng,
    );
    return [
      for (final p in result.valueOrNull ?? const <PlaceSuggestion>[])
        AddressSuggestion(
          id: p.placeId,
          primary: p.primary,
          secondary: p.secondary,
        ),
    ];
  }

  Future<void> _resolve(AddressSuggestion s) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref
        .read(placesClientProvider)
        .details(s.id, sessionToken: _session);
    if (!mounted) return;
    setState(() => _busy = false);
    result.when(ok: _choose, err: (f) => setState(() => _error = f.message));
  }

  Future<void> _locate() async {
    final go = await showLocationPrePrompt(context);
    if (!go || !mounted) return;
    setState(() => _busy = true);
    final failure = await ref
        .read(fulfillmentProvider.notifier)
        .useMyLocation();
    if (!mounted) return;
    setState(() => _busy = false);
    if (failure == null) {
      Navigator.of(context).pop(true);
    } else {
      showLocateFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final c = context.tokens;
    final places = ref.watch(placesClientProvider);
    final saved = ref.watch(savedAddressesProvider).value ?? const [];
    return Padding(
      padding: EdgeInsets.fromLTRB(s.s5, s.s5, s.s5, 0),
      child: ListView(
        children: [
          Row(
            children: [
              Expanded(child: Text('Where to?', style: context.text.titleL)),
              Prime29IconButton(
                icon: Prime29Icons.close,
                semanticLabel: 'Close',
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
          SizedBox(height: s.s4),
          if (places.isConfigured)
            AddressField(suggest: _suggest, onSelected: _resolve)
          else
            const InfoBanner(
              message:
                  'Address search turns on once the Google Maps key is added. '
                  'For now, pick a demo address below.',
            ),
          if (_busy) ...[
            SizedBox(height: s.s3),
            const LinearProgressIndicator(),
          ],
          if (_error != null) ...[
            SizedBox(height: s.s3),
            InfoBanner(tone: Tone.error, message: _error!),
          ],
          SizedBox(height: s.s3),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Prime29Icons.navigate, color: c.tomato),
            title: const Text('Use my current location'),
            onTap: _busy ? null : _locate,
          ),
          if (saved.isNotEmpty) ...[
            const SectionHeader(title: 'Saved'),
            for (final a in saved)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  a.label == 'Work' ? Prime29Icons.store : Prime29Icons.home,
                ),
                title: Text('${a.label} · ${a.line1}'),
                subtitle: Text(a.cityLine),
                onTap: a.lat == null
                    ? null
                    : () => _choose(
                        ResolvedAddress.fromAddress(a),
                        label: a.label,
                      ),
              ),
          ],
          if (!places.isConfigured) ...[
            const SectionHeader(title: 'Demo addresses'),
            for (final a in demoAddresses)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Prime29Icons.location),
                title: Text(a.line1),
                subtitle: Text(a.cityLine),
                onTap: () => _choose(a),
              ),
          ],
          SizedBox(height: s.s8),
        ],
      ),
    );
  }
}
