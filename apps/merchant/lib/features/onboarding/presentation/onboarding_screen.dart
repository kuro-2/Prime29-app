import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/loyalty/application/loyalty_controller.dart';
import 'package:merchant/features/loyalty/domain/loyalty_drafts.dart';
import 'package:merchant/features/onboarding/application/onboarding_controller.dart';
import 'package:merchant/features/onboarding/presentation/go_live_card.dart';
import 'package:merchant/features/onboarding/presentation/hours_editor.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';
import 'package:url_launcher/url_launcher.dart';

const cuisineChoices = [
  'Pizza',
  'Burgers',
  'Mexican',
  'Chinese',
  'Indian',
  'Thai',
  'Japanese',
  'Italian',
  'American',
  'Breakfast',
  'Salads',
  'Desserts',
];

/// Setup wizard (PRD §5.2): business → address → hours → how you serve →
/// delivery zone → payouts → menu → go live. Each step saves on Continue.
class OnboardingScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _titles = [
    'Your business',
    'Store address',
    'Opening hours',
    'How you serve',
    'Delivery area',
    'Payouts',
    'Menu',
    'Rewards',
    'Go live',
  ];

  int _step = 0;

  /// Loyalty template for the Rewards step (null = skip for now).
  String? _loyaltyTemplate = loyaltyTemplates.first.$1;
  bool _busy = false;
  String? _error;

  // Business
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _cuisine = <String>{};
  int _price = 2;

  // Address
  final _storeName = TextEditingController(text: 'Main');
  final _phone = TextEditingController();
  final _line1 = TextEditingController();
  final _city = TextEditingController();
  final _state = TextEditingController();
  final _zip = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _session = DateTime.now().microsecondsSinceEpoch.toString();

  // Hours, service, zone
  List<OpenRange> _hours = defaultHours();
  bool _delivery = true;
  bool _pickup = true;
  bool _curbside = false;
  int _prep = 20;
  double _miles = 3;
  final _fee = TextEditingController(text: '2.99');
  final _minOrder = TextEditingController(text: '10.00');

  @override
  void initState() {
    super.initState();
    final place = ref.read(workplaceProvider);
    if (place != null) {
      _name.text = place.restaurantName;
      _step = place.locationId == null ? 1 : 2;
    }
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _description,
      _storeName,
      _phone,
      _line1,
      _city,
      _state,
      _zip,
      _lat,
      _lng,
      _fee,
      _minOrder,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  OnboardingController get _ctl => ref.read(onboardingControllerProvider);

  static int? _cents(String s) {
    final v = double.tryParse(s.replaceAll(r'$', '').trim());
    return v == null ? null : (v * 100).round();
  }

  Future<String?> _save() async => switch (_step) {
    0 =>
      _name.text.trim().isEmpty
          ? 'Enter your restaurant name.'
          : await _ctl.saveBusiness(
              name: _name.text.trim(),
              cuisine: _cuisine.toList(),
              priceLevel: _price,
              description: _description.text.trim(),
            ),
    1 => await _saveAddress(),
    2 => await _ctl.saveHours(_hours),
    3 => await _ctl.saveFulfillment(
      delivery: _delivery,
      pickup: _pickup,
      curbside: _curbside,
      prepMinutes: _prep,
    ),
    4 when _delivery => switch ((_cents(_fee.text), _cents(_minOrder.text))) {
      (final fee?, final min?) => await _ctl.saveZone(
        miles: _miles,
        feeCents: fee,
        minOrderCents: min,
      ),
      _ => 'Enter the delivery fee and minimum as dollar amounts.',
    },
    7 => await _saveLoyalty(),
    _ => null,
  };

  Future<String?> _saveLoyalty() async {
    final template = _loyaltyTemplate;
    if (template == null) return null;
    // Re-visiting the step doesn't reset a program that's already set up.
    final existing = await ref.read(loyaltyConfigProvider.future);
    if (existing != null) return null;
    return await ref.read(loyaltyControllerProvider).applyTemplate(template);
  }

  Future<String?> _saveAddress() async {
    final lat = double.tryParse(_lat.text.trim());
    final lng = double.tryParse(_lng.text.trim());
    if (_line1.text.trim().isEmpty ||
        _city.text.trim().isEmpty ||
        !RegExp(r'^[A-Za-z]{2}$').hasMatch(_state.text.trim()) ||
        !RegExp(r'^\d{5}$').hasMatch(_zip.text.trim())) {
      return 'Enter the street, city, 2-letter state and 5-digit ZIP.';
    }
    if (lat == null || lng == null) {
      return 'Pick the address from search so we can place it on the map.';
    }
    if (_phone.text.replaceAll(RegExp(r'\D'), '').length != 10) {
      return 'Enter the store phone number.';
    }
    return await _ctl.saveLocation(
      name: _storeName.text.trim().isEmpty ? 'Main' : _storeName.text.trim(),
      phone: _phone.text.trim(),
      address: (
        line1: _line1.text.trim(),
        line2: null,
        city: _city.text.trim(),
        state: _state.text.trim(),
        zip: _zip.text.trim(),
        lat: lat,
        lng: lng,
      ),
    );
  }

  Future<void> _continue() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await _save();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
      if (err == null && _step < _titles.length - 1) _step++;
      if (_step == 4 && !_delivery) _step++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final last = _step == _titles.length - 1;
    return Scaffold(
      appBar: AppBar(
        title: Text('Set up · ${_titles[_step]}'),
        leading: _step == 0
            ? null
            : BackButton(
                onPressed: () => setState(() {
                  _error = null;
                  _step--;
                  if (_step == 4 && !_delivery) _step--;
                }),
              ),
        actions: [
          TextButton(
            onPressed: () =>
                unawaited(ref.read(authRepositoryProvider).signOut()),
            child: const Text('Sign out'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                LinearProgressIndicator(value: (_step + 1) / _titles.length),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.all(s.s5),
                    children: [
                      Text(_titles[_step], style: context.text.displayS),
                      SizedBox(height: s.s4),
                      _body(context),
                      if (_error != null) ...[
                        SizedBox(height: s.s3),
                        InfoBanner(tone: Tone.error, message: _error!),
                      ],
                    ],
                  ),
                ),
                StickyBottomBar(
                  child: PrimaryButton(
                    label: last ? 'Go to orders' : 'Continue',
                    loading: _busy,
                    onPressed: _busy
                        ? null
                        : last
                        ? () => context.go('/orders')
                        : _continue,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final s = context.space;
    final muted = context.text.bodyM.copyWith(color: context.tokens.inkMuted);
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Prime29TextField(
              label: 'Restaurant name',
              controller: _name,
              textCapitalization: TextCapitalization.words,
            ),
            SizedBox(height: s.s3),
            Prime29TextField(
              label: 'Short description (optional)',
              controller: _description,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
            SizedBox(height: s.s4),
            Text('Cuisine', style: context.text.label),
            SizedBox(height: s.s2),
            Wrap(
              spacing: s.s2,
              runSpacing: s.s2,
              children: [
                for (final c in cuisineChoices)
                  Prime29Chip(
                    label: c,
                    selected: _cuisine.contains(c),
                    onSelected: (on) => setState(
                      () => on ? _cuisine.add(c) : _cuisine.remove(c),
                    ),
                  ),
              ],
            ),
            SizedBox(height: s.s4),
            Text('Price range', style: context.text.label),
            SizedBox(height: s.s2),
            SegmentedSwitch<int>(
              value: _price,
              onChanged: (v) => setState(() => _price = v),
              options: const [
                SegmentOption(value: 1, label: r'$'),
                SegmentOption(value: 2, label: r'$$'),
                SegmentOption(value: 3, label: r'$$$'),
                SegmentOption(value: 4, label: r'$$$$'),
              ],
            ),
          ],
        );
      case 1:
        final places = ref.watch(placesClientProvider);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (places.isConfigured) ...[
              AddressField(
                suggest: (q) async => [
                  for (final p
                      in (await places.autocomplete(
                            q,
                            sessionToken: _session,
                          )).valueOrNull ??
                          const <PlaceSuggestion>[])
                    AddressSuggestion(
                      id: p.placeId,
                      primary: p.primary,
                      secondary: p.secondary,
                    ),
                ],
                onSelected: (sug) async {
                  final r = await places.details(
                    sug.id,
                    sessionToken: _session,
                  );
                  final a = r.valueOrNull;
                  if (a == null || !mounted) return;
                  setState(() {
                    _line1.text = a.line1;
                    _city.text = a.city;
                    _state.text = a.state;
                    _zip.text = a.zip;
                    _lat.text = '${a.lat}';
                    _lng.text = '${a.lng}';
                  });
                },
              ),
              SizedBox(height: s.s3),
            ] else ...[
              const InfoBanner(
                message:
                    'Address search turns on once the Google Maps key is '
                    'added. For now, enter the address and the map '
                    'coordinates (right-click the spot in Google Maps).',
              ),
              SizedBox(height: s.s3),
            ],
            Prime29TextField(label: 'Street address', controller: _line1),
            SizedBox(height: s.s3),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Prime29TextField(label: 'City', controller: _city),
                ),
                SizedBox(width: s.s3),
                Expanded(
                  child: Prime29TextField(
                    label: 'State',
                    controller: _state,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: [LengthLimitingTextInputFormatter(2)],
                  ),
                ),
                SizedBox(width: s.s3),
                Expanded(
                  flex: 2,
                  child: Prime29TextField(
                    label: 'ZIP',
                    controller: _zip,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(5),
                    ],
                  ),
                ),
              ],
            ),
            if (!places.isConfigured) ...[
              SizedBox(height: s.s3),
              Row(
                children: [
                  Expanded(
                    child: Prime29TextField(
                      label: 'Latitude',
                      controller: _lat,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                    ),
                  ),
                  SizedBox(width: s.s3),
                  Expanded(
                    child: Prime29TextField(
                      label: 'Longitude',
                      controller: _lng,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            SizedBox(height: s.s3),
            PhoneField(controller: _phone, label: 'Store phone'),
            SizedBox(height: s.s3),
            Prime29TextField(
              label: 'Location name',
              helper: 'Shown when you have more than one store.',
              controller: _storeName,
            ),
          ],
        );
      case 2:
        return WeeklyHours(
          value: _hours,
          onChanged: (v) => setState(() => _hours = v),
        );
      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ToggleRow(
              label: 'Delivery',
              value: _delivery,
              onChanged: (v) => setState(() => _delivery = v),
            ),
            ToggleRow(
              label: 'Pickup',
              value: _pickup,
              onChanged: (v) => setState(() => _pickup = v),
            ),
            ToggleRow(
              label: 'Curbside',
              help: 'Guests tap "I\'m here" and you bring it out.',
              value: _curbside,
              onChanged: (v) => setState(() => _curbside = v),
            ),
            SizedBox(height: s.s4),
            Text('Usual prep time', style: context.text.label),
            SizedBox(height: s.s2),
            PrepTimePicker(
              value: _prep,
              onChanged: (v) => setState(() => _prep = v),
            ),
          ],
        );
      case 4:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Deliver within ${_miles.toStringAsFixed(1)} miles',
              style: context.text.titleS,
            ),
            Slider.adaptive(
              value: _miles,
              min: 0.5,
              max: 10,
              divisions: 19,
              label: '${_miles.toStringAsFixed(1)} mi',
              onChanged: (v) => setState(() => _miles = v),
            ),
            SizedBox(height: s.s3),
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
                    label: 'Order minimum',
                    prefix: const Text(r'$'),
                    controller: _minOrder,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: s.s2),
            Text(
              'You can draw custom zones and add more later in Settings.',
              style: muted,
            ),
          ],
        );
      case 5:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Prime29 pays you through Stripe. Connect your bank account to '
              'take card, Apple Pay and Google Pay orders. It takes about '
              '5 minutes.',
              style: context.text.bodyL,
            ),
            SizedBox(height: s.s4),
            SecondaryButton(
              label: 'Connect payouts with Stripe',
              icon: Prime29Icons.coins,
              onPressed: () async {
                final r = await _ctl.payoutsLink();
                if (r.url != null) {
                  await launchUrl(
                    Uri.parse(r.url!),
                    mode: LaunchMode.externalApplication,
                  );
                } else if (mounted) {
                  setState(() => _error = r.error);
                }
              },
            ),
            SizedBox(height: s.s2),
            Text('You can also do this later from More.', style: muted),
          ],
        );
      case 6:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Build your menu in the Menu tab, or import a spreadsheet '
              '(CSV) of categories, items and prices.',
              style: context.text.bodyL,
            ),
            SizedBox(height: s.s4),
            SecondaryButton(
              label: 'Open the menu builder',
              icon: Prime29Icons.food,
              onPressed: () => context.go('/menu'),
            ),
          ],
        );
      case 7:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Reward regulars with points on every order. Pick a starting '
              'point; you can change it any time in More → Loyalty.',
              style: muted,
            ),
            SizedBox(height: s.s4),
            for (final (id, name, help) in loyaltyTemplates)
              RadioRow(
                label: name,
                subtitle: help,
                selected: _loyaltyTemplate == id,
                onTap: () => setState(() => _loyaltyTemplate = id),
              ),
            RadioRow(
              label: 'Not now',
              subtitle: 'You can add loyalty later.',
              selected: _loyaltyTemplate == null,
              onTap: () => setState(() => _loyaltyTemplate = null),
            ),
          ],
        );
      default:
        final rid = ref.watch(workplaceProvider)?.restaurantId;
        return rid == null
            ? const SizedBox.shrink()
            : GoLiveCard(restaurantId: rid);
    }
  }
}
