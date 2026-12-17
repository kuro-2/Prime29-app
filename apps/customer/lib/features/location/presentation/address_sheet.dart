import 'package:customer/features/discovery/application/discovery_providers.dart';
import 'package:customer/features/location/application/fulfillment_controller.dart';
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

/// The pre-prompt before the system location dialog (PRD §4.1).
Future<bool> showLocationPrePrompt(BuildContext context) async {
  final result = await showPrime29Sheet<bool>(
    context,
    builder: (context) {
      final s = context.space;
      return Padding(
        padding: EdgeInsets.fromLTRB(s.s6, s.s6, s.s6, s.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              Prime29Icons.location,
              size: s.s10,
              color: context.tokens.tomato,
            ),
            SizedBox(height: s.s4),
            Text('Find PCD near you', style: context.text.titleL),
            SizedBox(height: s.s2),
            Text(
              'We use your location only to show the restaurants that deliver '
              'to '
              'you and the nearest pickup spots. You can always type an '
              'address instead.',
              style: context.text.bodyM.copyWith(
                color: context.tokens.inkMuted,
              ),
            ),
            SizedBox(height: s.s6),
            PrimaryButton(
              label: 'Continue',
              onPressed: () => Navigator.of(context).pop(true),
            ),
            SizedBox(height: s.s2),
            Center(
              child: QuietButton(
                label: 'Not now',
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
          ],
        ),
      );
    },
  );
  return result ?? false;
}

void showLocateFailure(BuildContext context, LocateFailure failure) {
  final message = switch (failure) {
    LocateFailure.serviceOff =>
      'Location is turned off. Turn it on in Settings or enter an address.',
    LocateFailure.denied => 'No problem — enter your address instead.',
    LocateFailure.deniedForever =>
      'Location access is off for PCD. You can allow it in Settings, '
          'or enter an address.',
    LocateFailure.lookupFailed =>
      "We couldn't find a street address here. Please enter it instead.",
  };
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

/// Top 55%: the brand photo when uploaded to storage, else a warm
