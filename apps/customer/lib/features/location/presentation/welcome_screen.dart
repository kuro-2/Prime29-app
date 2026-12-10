import 'package:cached_network_image/cached_network_image.dart';
import 'package:customer/app/router.dart';
import 'package:customer/features/location/application/fulfillment_controller.dart';
import 'package:customer/features/location/presentation/address_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// DESIGN.md §8.1: photo on top, headline, "Use my location" /
/// "Enter an address". No sign-up wall; small "Sign in" link.
class WelcomeScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  bool _locating = false;

  Future<void> _useLocation() async {
    final go = await showLocationPrePrompt(context);
    if (!go || !mounted) return;
    setState(() => _locating = true);
    final failure = await ref
        .read(fulfillmentProvider.notifier)
        .useMyLocation();
    if (!mounted) return;
    setState(() => _locating = false);
    if (failure == null) {
      const HomeRoute().go(context);
    } else {
      showLocateFailure(context, failure);
    }
  }

  Future<void> _enterAddress() async {
    final picked = await showAddressSheet(context);
    if (picked && mounted) const HomeRoute().go(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      backgroundColor: c.paper,
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: size.height * 0.55,
                  child: const _WelcomeHero(),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    s.screenPhone,
                    s.s8,
                    s.screenPhone,
                    s.s6,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Good food, your way.',
                        style: context.text.displayL,
                      ),
                      SizedBox(height: s.s3),
                      Text(
                        'Order delivery or pickup from local favorites, and '
                        'earn rewards every time.',
                        style: context.text.bodyL.copyWith(color: c.inkMuted),
                      ),
                      SizedBox(height: s.s8),
                      PrimaryButton(
                        label: 'Use my location',
                        icon: Prime29Icons.navigate,
                        loading: _locating,
                        onPressed: _locating ? null : _useLocation,
                      ),
                      SizedBox(height: s.s3),
                      Center(
                        child: QuietButton(
                          label: 'Enter an address',
                          onPressed: _enterAddress,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: EdgeInsets.all(s.s2),
                child: QuietButton(
                  label: 'Sign in',
                  color: c.onInk,
                  onPressed: () => const SignInRoute().push<bool>(context),
                ),
              ),
            ),
          ),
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
            Text('Find food near you', style: context.text.titleL),
            SizedBox(height: s.s2),
            Text(
              'We use your location only to show restaurants that deliver to '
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
      'Location access is off for Prime29. You can allow it in Settings, '
          'or enter an address.',
    LocateFailure.lookupFailed =>
      "We couldn't find a street address here. Please enter it instead.",
  };
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

/// Top 55%: the brand photo when uploaded to storage, else a warm
/// illustration of the three cuisines.
class _WelcomeHero extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    final url = mediaUrl('brand/welcome.jpg');
    final illustration = ColoredBox(
      color: c.tomatoTint,
      child: SafeArea(
        bottom: false,
        child: Center(
          child: Wrap(
            spacing: s.s6,
            runSpacing: s.s6,
            alignment: WrapAlignment.center,
            children: [
              for (final icon in [
                Prime29Icons.pizza,
                Prime29Icons.burger,
                Prime29Icons.mexican,
                Prime29Icons.dessert,
                Prime29Icons.coffee,
              ])
                Icon(icon, size: s.s16, color: c.tomato),
            ],
          ),
        ),
      ),
    );
    if (url == null) return ExcludeSemantics(child: illustration);
    return ExcludeSemantics(
      child: CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        placeholder: (_, _) => illustration,
        errorWidget: (_, _, _) => illustration,
      ),
    );
  }
}
