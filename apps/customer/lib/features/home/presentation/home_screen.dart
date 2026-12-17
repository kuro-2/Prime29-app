import 'dart:async';

import 'package:customer/app/providers.dart';
import 'package:customer/app/router.dart';
import 'package:customer/features/cut/application/cut_providers.dart';
import 'package:customer/features/home/presentation/review_sheet.dart';
import 'package:customer/features/orders/application/order_providers.dart';
import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:customer/features/pcd/domain/pcd_content.dart';
import 'package:customer/features/rewards/application/rewards_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';
import 'package:video_player/video_player.dart';

/// Home: a full-screen reel of the restaurants (story bars, tap left/right),
/// the venue's name with Reserve / Order, and a strip for The Cut or a
/// live order.
///
/// Performance: only the visible slide has a video controller; it pauses
/// when another tab or page covers Home or the app goes to the background,
/// and reduce-motion shows the still poster instead.
class HomeScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _progress = AnimationController(vsync: this)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _go(_index + 1);
    });
  int _index = 0;
  VideoPlayerController? _video;
  bool _visible = true;
  bool _foreground = true;
  bool _reviewChecked = false;

  ReelSlide get _slide => reel[_index];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible =
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    if (visible != _visible || _video == null && _progress.duration == null) {
      _visible = visible;
      _sync();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  bool get _playing => _visible && _foreground;

  /// Starts the slide's timer and video, or pauses both.
  void _sync() {
    if (_progress.duration == null) _load();
    if (_playing) {
      if (!context.reduceMotion) _progress.forward();
      unawaited(_video?.play());
    } else {
      _progress.stop();
      unawaited(_video?.pause());
    }
  }

  void _load() {
    final old = _video;
    _video = null;
    unawaited(old?.dispose());
    _progress
      ..duration = Duration(seconds: _slide.seconds)
      ..value = 0;
    final src = _slide.video;
    if (src == null || context.reduceMotion) return;
    final controller = VideoPlayerController.asset(
      src,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _video = controller;
    unawaited(
      controller
          .initialize()
          .then((_) async {
            if (!mounted || _video != controller) return;
            await controller.setVolume(0);
            await controller.setLooping(true);
            if (_playing) await controller.play();
            if (mounted) setState(() {});
          })
          .catchError((Object _) {
            // Poster stays up when a device can't play the clip.
          }),
    );
  }

  void _go(int next) {
    setState(() => _index = next % reel.length);
    _load();
    _sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _progress.dispose();
    unawaited(_video?.dispose());
    super.dispose();
  }

  /// After dinner (a finished order not yet rated), ask how it was once.
  void _maybeAskForReview(List<OrderDetail> orders) {
    if (_reviewChecked) return;
    _reviewChecked = true;
    final reviewed = ref.read(experienceProvider).reviewed;
    final now = ref.read(clockProvider)();
    final due = orders
        .where(
          (o) =>
              o.order.status.isFinished &&
              o.rated == null &&
              !reviewed.contains(o.order.id) &&
              now.difference(o.order.completedAt ?? o.order.createdAt).inDays <
                  3,
        )
        .firstOrNull;
    if (due == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(showReviewSheet(context, due));
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    final user = ref.watch(currentUserProvider);
    final venue = venueById(_slide.venueId);
    final orders = ref.watch(myOrdersProvider).value;
    if (orders != null) _maybeAskForReview(orders);
    final active = orders?.where((o) => o.order.status.isActive).firstOrNull;
    final video = _video;
    final width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      backgroundColor: c.deep,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Media: poster always, the clip over it once it can play.
          RepaintBoundary(
            child: Stack(
              fit: StackFit.expand,
              children: [
                CoverImage(_slide.poster, semanticLabel: _slide.label),
                if (video != null && video.value.isInitialized)
                  ExcludeSemantics(
                    child: FittedBox(
                      fit: BoxFit.cover,
                      clipBehavior: Clip.hardEdge,
                      child: SizedBox(
                        width: video.value.size.width,
                        height: video.value.size.height,
                        child: VideoPlayer(video),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Shades for legibility.
          Align(
            alignment: Alignment.topCenter,
            child: _Shade(height: 170, top: true, color: c.deep),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: _Shade(height: 340, top: false, color: c.deep),
          ),
          // Tap zones: back on the left third, forward on the right.
          Positioned(
            left: 0,
            top: 110,
            bottom: 220,
            width: width * 0.35,
            child: Semantics(
              button: true,
              label: 'Previous',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _go(_index - 1 + reel.length),
              ),
            ),
          ),
          Positioned(
            right: 0,
            top: 110,
            bottom: 220,
            width: width * 0.65,
            child: Semantics(
              button: true,
              label: 'Next',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _go(_index + 1),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(s.s4, s.s2, s.s4, 0),
              child: Column(
                children: [
                  ReelBars(
                    count: reel.length,
                    index: _index,
                    progress: _progress,
                  ),
                  SizedBox(height: s.s3 + 2),
                  Row(
                    children: [
                      const BrandMark(
                        PcdAssets.logo,
                        height: 24,
                        label: 'Prime Concepts Detroit',
                      ),
                      const Spacer(),
                      ConciergeButton(
                        onMedia: true,
                        onPressed: () => unawaited(
                          const ConciergeRoute().push<void>(context),
                        ),
                      ),
                      SizedBox(width: s.s2),
                      if (user != null) ...[
                        CircleAction(
                          onMedia: true,
                          semanticLabel: 'Wallet',
                          icon: Prime29Icons.qrCode,
                          onPressed: () => unawaited(
                            const WalletRoute().push<void>(context),
                          ),
                        ),
                        SizedBox(width: s.s2),
                        _ProfileButton(email: user.email),
                      ] else
                        CircleAction(
                          onMedia: true,
                          semanticLabel: 'Sign in',
                          icon: Prime29Icons.account,
                          onPressed: () => const CutRoute().go(context),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: s.s5,
            right: s.s5,
            bottom: s.s5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Kicker('Now showing', color: c.soft),
                SizedBox(height: s.s1),
                Semantics(
                  header: true,
                  liveRegion: true,
                  label: venue.name,
                  excludeSemantics: true,
                  child: Text.rich(
                    TextSpan(
                      text: venue.name,
                      children: [
                        TextSpan(
                          text: '.',
                          style: TextStyle(color: c.red),
                        ),
                      ],
                    ),
                    style: context.text.displayM.copyWith(height: 1.1),
                  ),
                ),
                SizedBox(height: s.s4),
                Row(
                  children: [
                    PillButton(
                      label: 'Reserve',
                      onPressed: () => unawaited(
                        BookRoute(venue: venue.id).push<void>(context),
                      ),
                    ),
                    SizedBox(width: s.s2 + 2),
                    PillButton(
                      label: 'Order',
                      onPressed: () => const OrderTabRoute().go(context),
                    ),
                  ],
                ),
                SizedBox(height: s.s4),
                if (active != null)
                  _OrderStrip(detail: active)
                else
                  const _CutStrip(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Shade extends StatelessWidget {
  const new({required this.height, required this.top, required this.color});

  final double height;
  final bool top;
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SizedBox(
      height: height,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: top ? Alignment.topCenter : Alignment.bottomCenter,
            end: top ? Alignment.bottomCenter : Alignment.topCenter,
            colors: top
                ? [
                    color.withValues(alpha: 0.55),
                    color.withValues(alpha: 0.28),
                    color.withValues(alpha: 0),
                  ]
                : [
                    color.withValues(alpha: 0.72),
                    color.withValues(alpha: 0.5),
                    color.withValues(alpha: 0.2),
                    color.withValues(alpha: 0),
                  ],
            stops: top ? const [0, 0.45, 1] : const [0, 0.3, 0.62, 1],
          ),
        ),
      ),
    ),
  );
}

class _ProfileButton extends ConsumerWidget {
  const new({required this.email});

  final String? email;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(myProfileProvider).value?.fullName;
    return CircleAction(
      onMedia: true,
      semanticLabel: 'Profile',
      initials: InitialsAvatar.initialsOf(
        name == null || name.isEmpty ? (email ?? 'Guest') : name,
      ),
      onPressed: () => unawaited(const AccountRoute().push<void>(context)),
    );
  }
}

/// Member: tier and points to the next credit. Guest: the invitation to
/// sign in.
class _CutStrip extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tokens;
    final t = context.text;
    final member = ref.watch(isMemberProvider);
    final points = ref.watch(cutPointsProvider);
    final fmt = NumberFormat.decimalPattern('en_US');
    const logo = BrandMark(PcdAssets.theCut, height: 26);
    if (!member) {
      return MediaStrip(
        label: 'The Cut. Exclusive, members only. Sign in',
        onTap: () => const CutRoute().go(context),
        child: Row(
          children: [
            logo,
            SizedBox(width: context.space.s3),
            Expanded(
              child: Text(
                'Exclusive · Members Only',
                style: t.bodyS.copyWith(color: c.soft),
              ),
            ),
            Text('SIGN IN ›', style: t.caps.copyWith(fontSize: 12)),
          ],
        ),
      );
    }
    final toNext = pointsToNextCredit(points);
    return MediaStrip(
      label:
          'The Cut. Diamond, ${fmt.format(points)} points. '
          '${fmt.format(toNext)} to your next \$250',
      onTap: () => const CutRoute().go(context),
      child: Row(
        children: [
          logo,
          SizedBox(width: context.space.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Diamond · ${fmt.format(points)} pts',
                        style: t.bodyS.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      '${fmt.format(toNext)} pts to next \$250',
                      style: t.bodyS.copyWith(color: c.soft),
                    ),
                  ],
                ),
                SizedBox(height: context.space.s2 - 2),
                RedProgress(
                  value: 1 - toNext / cutCreditPoints,
                  track: c.ink.withValues(alpha: 0.25),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A live order: status, where, ETA and a red progress bar.
class _OrderStrip extends ConsumerWidget {
  const new({required this.detail});

  final OrderDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tokens;
    final t = context.text;
    final o = detail.order;
    final delivery = o.mode == FulfillmentMode.delivery;
    final title = switch (o.status) {
      OrderStatus.placed => 'Order sent',
      OrderStatus.accepted => 'Order confirmed',
      OrderStatus.preparing => 'In the kitchen',
      OrderStatus.ready => delivery ? 'Waiting for the driver' : 'Ready',
      OrderStatus.outForDelivery => 'On its way',
      _ => 'Your order',
    };
    final progress = switch (o.status) {
      OrderStatus.placed => 0.15,
      OrderStatus.accepted => 0.3,
      OrderStatus.preparing => 0.55,
      OrderStatus.ready => delivery ? 0.7 : 0.95,
      OrderStatus.outForDelivery => 0.85,
      _ => 0.1,
    };
    final eta = o.promisedAt == null ? '—' : UsFormat.time(o.promisedAt!);
    return MediaStrip(
      label: '$title from ${detail.place.restaurantName}, ETA $eta',
      onTap: () => unawaited(OrderRoute(id: o.id).push<void>(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                delivery ? Prime29Icons.delivery : Prime29Icons.bag,
                size: 20,
              ),
              SizedBox(width: context.space.s2 + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.titleS.copyWith(fontSize: 14)),
                    Text(
                      detail.place.restaurantName,
                      style: t.bodyS.copyWith(color: c.soft),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Kicker(delivery ? 'Arrives' : 'Ready', color: c.soft),
                  Text(eta, style: t.titleM.copyWith(fontSize: 16)),
                ],
              ),
            ],
          ),
          SizedBox(height: context.space.s2),
          RedProgress(value: progress, track: c.ink.withValues(alpha: 0.25)),
        ],
      ),
    );
  }
}
