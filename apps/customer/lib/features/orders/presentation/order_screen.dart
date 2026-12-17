import 'dart:async';

import 'package:customer/app/providers.dart';
import 'package:customer/app/router.dart';
import 'package:customer/features/notifications/push_service.dart';
import 'package:customer/features/orders/application/order_providers.dart';
import 'package:customer/features/orders/presentation/order_sheets.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';
import 'package:url_launcher/url_launcher.dart';

const _pushAskedKey = 'push.asked.v1';

/// Live order tracker (DESIGN.md §8.7), opened right after checkout, from
/// Orders, or from a push notification.
class OrderScreen extends ConsumerStatefulWidget {
  const new({required this.orderId, this.justPlaced = false, super.key});

  final String orderId;
  final bool justPlaced;

  @override
  ConsumerState<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends ConsumerState<OrderScreen> {
  late bool _celebrating = widget.justPlaced;

  @override
  void initState() {
    super.initState();
    if (widget.justPlaced) {
      unawaited(_afterPlaced());
    }
  }

  Future<void> _afterPlaced() async {
    // DESIGN §6.2 #8: the confirmation moment never outstays its welcome.
    await Future<void>.delayed(Prime29Motion.standard.confirmationMax);
    if (!mounted) return;
    setState(() => _celebrating = false);
    // Ask for notifications once, at the moment they're obviously useful.
    final prefs = ref.read(prefsProvider);
    final push = ref.read(pushServiceProvider);
    if (push.isConfigured && !(prefs.getBool(_pushAskedKey) ?? false)) {
      await prefs.setBool(_pushAskedKey, true);
      await push.requestPermission();
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(liveOrderProvider(widget.orderId));
    final now = ref.watch(ticker).value ?? DateTime.now();
    final body = switch (async) {
      AsyncData(:final value) => _Tracker(detail: value, now: now),
      AsyncError() => EmptyState(
        icon: Prime29Icons.warning,
        title: "We couldn't load your order",
        message: 'Check your connection and try again.',
        actionLabel: 'Try again',
        onAction: () => ref.invalidate(liveOrderProvider(widget.orderId)),
      ),
      _ => const _TrackerSkeleton(),
    };
    return Stack(
      children: [
        AppScaffold(
          title: 'Order Status',
          leading: widget.justPlaced
              ? Prime29IconButton(
                  icon: Prime29Icons.close,
                  semanticLabel: 'Close',
                  onPressed: () => const HomeRoute().go(context),
                )
              : null,
          body: body,
        ),
        if (_celebrating) const _Confirmation(),
      ],
    );
  }
}

/// The confirmation moment: a check that pops in over the tracker.
class _Confirmation extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final motion = context.motion;
    return Positioned.fill(
      child: ColoredBox(
        color: context.tokens.paper,
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: reduce ? 1 : 0.6, end: 1),
            duration: reduce ? Duration.zero : motion.gentle.duration,
            curve: motion.gentle.curve,
            builder: (context, v, child) => Opacity(
              opacity: v.clamp(0, 1),
              child: Transform.scale(scale: v, child: child),
            ),
            child: Semantics(
              liveRegion: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Prime29Icons.checkCircleFill,
                    size: context.space.s8 * 2,
                    color: context.tokens.basil,
                  ),
                  SizedBox(height: context.space.s4),
                  Text('Order placed!', style: context.text.displayM),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tracker extends ConsumerWidget {
  const new({required this.detail, required this.now});

  final OrderDetail detail;
  final DateTime now;

  static String _detail(String label, bool delivery) => switch (label) {
    'Received' => 'We’ve got your order',
    'Confirmed' => 'The restaurant accepted it',
    'Preparing' => 'The kitchen is on it',
    'Ready' => delivery ? 'Waiting for your driver' : 'Ready at the counter',
    'Picked up' => 'Your driver has it',
    'On its way' => 'Headed your way',
    _ => delivery ? 'At your door' : 'In your hands',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = detail.order;
    final view = TrackerView.of(o, now);
    final s = context.space;
    final t = context.text;
    final c = context.tokens;
    final isDelivery = o.mode == FulfillmentMode.delivery;

    return ListView(
      padding: EdgeInsets.fromLTRB(s.s4, s.s2, s.s4, s.s8),
      children: [
        StripePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Kicker(
                view.isActive
                    ? (isDelivery
                          ? 'Estimated Arrival'
                          : 'Estimated Ready Time')
                    : 'Order Status',
                color: c.soft,
              ),
              SizedBox(height: s.s2),
              Semantics(
                liveRegion: true,
                child: Text(view.headline, style: t.titleL),
              ),
              if (view.etaLabel.isNotEmpty)
                Text(
                  view.etaLabel,
                  style: t.displayM.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              if (view.etaDetail.isNotEmpty)
                Text(view.etaDetail, style: t.bodyM.copyWith(color: c.soft)),
              SizedBox(height: s.s3),
              RedProgress(
                value: view.currentIndex < 0
                    ? 0
                    : (view.currentIndex + 1) / view.steps.length,
              ),
            ],
          ),
        ),
        SizedBox(height: s.s4),
        if (DriverMap.canShow(detail.order, active: view.isActive)) ...[
          DriverMap(order: detail.order, store: detail.place),
          SizedBox(height: s.s3),
        ],
        _PlaceCard(detail: detail, view: view),
        SizedBox(height: s.s4),
        if (view.currentIndex < 0)
          const InfoBanner(
            tone: Tone.error,
            message: 'This order was cancelled. Any charge is refunded.',
          )
        else
          for (final (i, step) in view.steps.indexed)
            TimelineStep(
              title: step.label,
              detail: _detail(step.label, isDelivery),
              state: i < view.currentIndex
                  ? StepState.complete
                  : i == view.currentIndex
                  ? StepState.editing
                  : StepState.indexed,
            ),
        SizedBox(height: s.s4),
        if (view.canCheckIn)
          PrimaryButton(
            label: o.mode == FulfillmentMode.curbside
                ? "I'm here"
                : "I'm here to pick up",
            icon: Prime29Icons.car,
            onPressed: () => unawaited(showArrivedSheet(context, ref, o)),
          ),
        if (o.arrivedAt != null && view.isActive)
          const InfoBanner(
            tone: Tone.success,
            message: "We've let the restaurant know you're here.",
          ),
        if (o.status.isFinished && o.pointsEarned > 0) ...[
          SizedBox(height: s.s3),
          PointsEarnedBanner(points: o.pointsEarned),
        ],
        if (o.status.isFinished && detail.rated == null) ...[
          SizedBox(height: s.s3),
          RatingCard(order: o, isDelivery: isDelivery),
        ],
        SizedBox(height: s.s3),
        _Summary(detail: detail),
        SizedBox(height: s.s2),
        Wrap(
          spacing: s.s2,
          children: [
            QuietButton(
              label: 'Need help?',
              onPressed: () => unawaited(showHelpSheet(context, ref, o.id)),
            ),
            if (view.canCancel)
              QuietButton(
                label: 'Cancel order',
                onPressed: () => unawaited(_cancel(context, ref)),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog.adaptive(
        title: const Text('Cancel this order?'),
        content: const Text(
          "You'll get a full refund. The restaurant hasn't started it yet.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep order'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel order'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final error = await ref.read(orderActionsProvider).cancel(detail.order.id);
    if (!context.mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    } else {
      await HapticFeedback.lightImpact();
    }
  }
}

/// Live courier position for delivery orders (DoorDash/Uber report it;
/// updates arrive with the order over Realtime). Needs a Maps key.
class DriverMap extends ConsumerWidget {
  const new({required this.order, required this.store, super.key});

  final Order order;
  final OrderPlace store;

  static bool canShow(Order o, {required bool active}) =>
      active &&
      o.mode == FulfillmentMode.delivery &&
      o.driverSnapshot?['lat'] is num &&
      o.driverSnapshot?['lng'] is num;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!(ref.watch(mapsReadyProvider).value ?? false)) {
      return const SizedBox.shrink();
    }
    final d = order.driverSnapshot!;
    final driver = gm.LatLng(
      (d['lat'] as num).toDouble(),
      (d['lng'] as num).toDouble(),
    );
    final a = order.addressSnapshot;
    final home = a?['lat'] is num
        ? gm.LatLng((a!['lat'] as num).toDouble(), (a['lng'] as num).toDouble())
        : null;
    final s = context.space;
    return Semantics(
      label: 'Map showing your driver',
      child: ClipRRect(
        borderRadius: context.radius.rL,
        child: SizedBox(
          height: s.s16 * 3,
          child: gm.GoogleMap(
            initialCameraPosition: gm.CameraPosition(target: driver, zoom: 14),
            zoomControlsEnabled: false,
            myLocationButtonEnabled: false,
            mapToolbarEnabled: false,
            markers: {
              gm.Marker(
                markerId: const gm.MarkerId('driver'),
                position: driver,
                infoWindow: gm.InfoWindow(
                  title: d['name'] as String? ?? 'Your driver',
                ),
                icon: gm.BitmapDescriptor.defaultMarkerWithHue(
                  gm.BitmapDescriptor.hueAzure,
                ),
              ),
              gm.Marker(
                markerId: const gm.MarkerId('store'),
                position: gm.LatLng(store.lat, store.lng),
                infoWindow: gm.InfoWindow(title: store.restaurantName),
              ),
              if (home != null)
                gm.Marker(
                  markerId: const gm.MarkerId('home'),
                  position: home,
                  infoWindow: const gm.InfoWindow(title: 'You'),
                  icon: gm.BitmapDescriptor.defaultMarkerWithHue(
                    gm.BitmapDescriptor.hueGreen,
                  ),
                ),
            },
          ),
        ),
      ),
    );
  }
}

/// Map-style area: the destination or store, driver, and Directions.
class _PlaceCard extends StatelessWidget {
  const new({required this.detail, required this.view});

  final OrderDetail detail;
  final TrackerView view;

  Future<void> _directions() async {
    final p = detail.place;
    final uri = defaultTargetPlatform == TargetPlatform.iOS
        ? Uri.parse('https://maps.apple.com/?daddr=${p.lat},${p.lng}')
        : Uri.parse(
            'https://www.google.com/maps/dir/?api=1&destination=${p.lat},${p.lng}',
          );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final o = detail.order;
    final p = detail.place;
    final s = context.space;
    final c = context.tokens;
    final isDelivery = o.mode == FulfillmentMode.delivery;
    final driver = o.driverSnapshot;
    final tracking = o.deliveryTrackingUrl;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: context.radius.rL,
      ),
      child: Padding(
        padding: EdgeInsets.all(s.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: s.s6,
                  backgroundColor: c.tomatoTint,
                  child: Icon(
                    isDelivery
                        ? (o.status == OrderStatus.outForDelivery
                              ? Prime29Icons.delivery
                              : Prime29Icons.cooking)
                        : Prime29Icons.store,
                    color: c.tomato,
                  ),
                ),
                SizedBox(width: s.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.restaurantName, style: context.text.titleM),
                      Text(
                        isDelivery
                            ? 'To ${o.addressSnapshot?['line1'] ?? 'you'}'
                            : '${p.line1}, ${p.city}',
                        style: context.text.bodyM.copyWith(color: c.inkMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (driver != null && driver['name'] != null) ...[
              SizedBox(height: s.s3),
              Text(
                '${driver['name']} is bringing your order',
                style: context.text.bodyM,
              ),
            ],
            if (view.isActive) ...[
              SizedBox(height: s.s3),
              Wrap(
                spacing: s.s2,
                runSpacing: s.s2,
                children: [
                  if (!isDelivery)
                    SecondaryButton(
                      label: 'Directions',
                      icon: Prime29Icons.navigate,
                      expand: false,
                      onPressed: () => unawaited(_directions()),
                    ),
                  if (isDelivery && tracking != null)
                    SecondaryButton(
                      label: 'Live map',
                      icon: Prime29Icons.location,
                      expand: false,
                      onPressed: () => unawaited(
                        launchUrl(
                          Uri.parse(tracking),
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                    ),
                  if (p.phone != null)
                    SecondaryButton(
                      label: 'Call store',
                      icon: Prime29Icons.phone,
                      expand: false,
                      onPressed: () =>
                          unawaited(launchUrl(Uri.parse('tel:${p.phone}'))),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const new({required this.detail});

  final OrderDetail detail;

  @override
  Widget build(BuildContext context) {
    final o = detail.order;
    final count = o.orderItems.fold<int>(0, (a, i) => a + i.quantity);
    // ExpansionTile paints ink on the nearest Material, so the card is one.
    return Material(
      color: context.tokens.surface,
      borderRadius: context.radius.rL,
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          title: Text(
            'Order #${o.shortCode} · $count ${count == 1 ? 'item' : 'items'}',
            style: context.text.titleS,
          ),
          subtitle: Text(Money(o.totalCents).format()),
          childrenPadding: EdgeInsets.fromLTRB(
            context.space.s4,
            0,
            context.space.s4,
            context.space.s3,
          ),
          children: [
            for (final i in o.orderItems)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text('${i.quantity}× ${i.nameSnapshot}'),
                subtitle: i.modifiers.isEmpty
                    ? null
                    : Text(i.modifiers.map((m) => m.name).join(', ')),
                trailing: Text(Money(i.lineTotalCents).format()),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: QuietButton(
                label: 'View receipt',
                onPressed: () =>
                    unawaited(ReceiptRoute(id: o.id).push<void>(context)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrackerSkeleton extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return Padding(
      padding: EdgeInsets.all(s.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Skeleton(width: s.s8 * 6, height: s.s6),
          SizedBox(height: s.s3),
          Skeleton(width: s.s8 * 4, height: s.s8),
          SizedBox(height: s.s4),
          Skeleton(height: s.s8 * 3),
        ],
      ),
    );
  }
}
