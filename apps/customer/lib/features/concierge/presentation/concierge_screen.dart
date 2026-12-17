import 'dart:async';

import 'package:customer/app/router.dart';
import 'package:customer/features/concierge/domain/concierge_brain.dart';
import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:customer/features/pcd/domain/pcd_content.dart';
import 'package:customer/features/reserve/application/reserve_draft.dart';
import 'package:customer/features/rewards/application/rewards_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/prime29_ui.dart';

class _Msg {
  const new(this.line, {this.action});

  final ChatLine line;
  final ConciergeAction? action;
}

/// Prima, the PCD concierge: a chat that answers from what the app knows
/// about each restaurant and hands off to booking, ordering and events.
/// Replies are written on the device; nothing is sent anywhere.
class ConciergeScreen extends ConsumerStatefulWidget {
  const new({this.ask, super.key});

  /// A question to send as soon as the chat opens.
  final String? ask;

  @override
  ConsumerState<ConciergeScreen> createState() => _ConciergeScreenState();
}

class _ConciergeScreenState extends ConsumerState<ConciergeScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<_Msg> _msgs = [];
  bool _typing = false;
  bool _history = false;
  List<ChatLine>? _viewing;
  Timer? _reply;

  @override
  void initState() {
    super.initState();
    final first = ref.read(myProfileProvider).value?.firstName;
    _msgs.add(
      _Msg(
        ChatLine(
          fromMe: false,
          text: ConciergeBrain.greeting(first, DateTime.now()),
        ),
      ),
    );
    final ask = widget.ask?.trim();
    if (ask != null && ask.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _send(
          ask == 'membership' ? 'I have a question about The Cut' : ask,
        ),
      );
    }
  }

  @override
  void dispose() {
    _reply?.cancel();
    _archive();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _archive() {
    ref.read(experienceProvider.notifier).archiveChat([
      for (final m in _msgs) m.line,
    ]);
  }

  void _toEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;

      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: context.reduceMotion
            ? Duration.zero
            : context.motion.base.duration,
        curve: Curves.easeOut,
      );
    });
  }

  void _send(String text) {
    final t = text.trim();
    if (t.isEmpty || _typing) return;
    _input.clear();
    setState(() {
      _msgs.add(_Msg(ChatLine(fromMe: true, text: t)));
      _typing = true;
    });
    _toEnd();
    final reply = ConciergeBrain.reply(t);
    _reply = Timer(
      context.reduceMotion ? Duration.zero : const Duration(milliseconds: 650),
      () {
        if (!mounted) return;
        setState(() {
          _typing = false;
          _msgs.add(
            _Msg(
              ChatLine(fromMe: false, text: reply.text),
              action: reply.action,
            ),
          );
        });
        _toEnd();
      },
    );
  }

  void _newChat() {
    _archive();
    _reply?.cancel();
    final first = ref.read(myProfileProvider).value?.firstName;
    setState(() {
      _typing = false;
      _msgs
        ..clear()
        ..add(
          _Msg(
            ChatLine(
              fromMe: false,
              text: ConciergeBrain.greeting(first, DateTime.now()),
            ),
          ),
        );
    });
  }

  void _act(ConciergeAction a) {
    switch (a) {
      case ReserveAction(:final venueId):
        unawaited(BookRoute(venue: venueId).push<void>(context));
      case OrderAction():
        const OrderTabRoute().go(context);
      case EventsAction():
        const ReserveRoute(tab: 'events').go(context);
      case PrivateEventsAction():
        unawaited(const PrivateEventsRoute().push<void>(context));
      case GiftCardAction():
        const OrderTabRoute(mode: 'gift').go(context);
      case RsvpAction():
        unawaited(const SocialsRoute().push<void>(context));
      case CallAction(:final phone):
        unawaited(callPhone(phone));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_history) return _historyView(context);
    final c = context.tokens;
    final t = context.text;
    final s = context.space;
    return Scaffold(
      body: Column(
        children: [
          // Header.
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    PcdBackButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    SizedBox(width: s.s3),
                    ClipOval(
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: c.lineStrong),
                        ),
                        child: Image.asset(
                          PcdAssets.prima,
                          package: PcdAssets.package,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          cacheWidth: 132,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                    SizedBox(width: s.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const PcdTitle('Prima', large: false),
                          Text(
                            'Your PCD Concierge · evenings, curated',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodyS.copyWith(color: c.inkMuted),
                          ),
                          Text(
                            _typing ? '● Typing…' : '● Online',
                            style: t.labelS.copyWith(
                              fontWeight: FontWeight.w400,
                              color: c.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _RoundIcon(
                      icon: Prime29Icons.history,
                      label: 'Chat history',
                      onTap: () => setState(() => _history = true),
                    ),
                    const SizedBox(width: 8),
                    _RoundIcon(
                      icon: Prime29Icons.plus,
                      label: 'New chat',
                      onTap: _newChat,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              itemCount: _msgs.length + 1 + (_typing ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Center(
                    child: Text(
                      'Today',
                      style: t.labelS.copyWith(
                        color: c.inkSubtle,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  );
                }
                if (i > _msgs.length) {
                  return const _Bubble(fromMe: false, text: '…');
                }
                final m = _msgs[i - 1];
                return Column(
                  crossAxisAlignment: m.line.fromMe
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    _Bubble(fromMe: m.line.fromMe, text: m.line.text),
                    if (m.action != null) ...[
                      const SizedBox(height: 8),
                      _ActionCard(
                        action: m.action!,
                        onTap: () => _act(m.action!),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
          // Composer.
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.bar,
              border: Border(top: BorderSide(color: c.line)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 34,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: conciergeStarters.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, i) => ChoicePill(
                          label: conciergeStarters[i],
                          selected: false,
                          height: 34,
                          onTap: () => _send(conciergeStarters[i]),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _input,
                              textInputAction: TextInputAction.send,
                              onSubmitted: _send,
                              decoration: InputDecoration(
                                hintText: 'Ask me anything…',
                                filled: true,
                                fillColor: c.surface,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: context.radius.rFull,
                                  borderSide: BorderSide(color: c.lineStrong),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: context.radius.rFull,
                                  borderSide: BorderSide(color: c.lineStrong),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Semantics(
                            button: true,
                            label: 'Send',
                            child: Material(
                              color: c.tomato,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => _send(_input.text),
                                child: SizedBox.square(
                                  dimension: 46,
                                  child: Icon(
                                    Prime29Icons.arrowUp,
                                    color: c.onTomato,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _historyView(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final chats = ref.watch(experienceProvider).chats;
    final viewing = _viewing;
    return PcdPage(
      title: viewing == null ? 'Past chats' : 'Chat',
      subtitle: viewing == null
          ? 'Your conversations with Prima, kept on this phone.'
          : '${viewing.length} messages',
      onBack: () => setState(() {
        if (_viewing != null) {
          _viewing = null;
        } else {
          _history = false;
        }
      }),
      bottom: viewing == null
          ? null
          : PrimaryButton(
              label: 'Continue This Chat',
              onPressed: () => setState(() {
                _archive();
                _msgs
                  ..clear()
                  ..addAll([for (final l in viewing) _Msg(l)]);
                _viewing = null;
                _history = false;
                _toEnd();
              }),
            ),
      children: [
        if (viewing != null)
          for (final l in viewing)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Align(
                alignment: l.fromMe
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: _Bubble(fromMe: l.fromMe, text: l.text),
              ),
            )
        else if (chats.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Text(
              'No past chats yet. They’ll show up here after you leave a '
              'conversation.',
              textAlign: TextAlign.center,
              style: t.bodyS.copyWith(fontSize: 13, color: c.inkMuted),
            ),
          )
        else
          for (final chat in chats)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PcdCard(
                radius: BorderRadius.circular(14),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                onTap: () => setState(() => _viewing = chat),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chat
                          .firstWhere((l) => l.fromMe, orElse: () => chat.first)
                          .text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleS,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${chat.length} messages',
                      style: t.bodyS.copyWith(color: c.inkMuted),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const new({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: CircleBorder(side: BorderSide(color: c.lineStrong)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(
            dimension: 38,
            child: Icon(icon, size: 18, color: c.ink),
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const new({required this.fromMe, required this.text});

  final bool fromMe;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.8,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: fromMe ? c.ink : c.surface,
          border: Border.all(color: fromMe ? c.ink : c.lineStrong),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(fromMe ? 18 : 4),
            bottomRight: Radius.circular(fromMe ? 4 : 18),
          ),
        ),
        child: Text(
          text,
          style: context.text.bodyM.copyWith(
            color: fromMe ? c.paper : c.ink,
            height: 1.45,
          ),
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const new({required this.action, required this.onTap});

  final ConciergeAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final venue = switch (action) {
      ReserveAction(:final venueId) => venueById(venueId),
      _ => null,
    };
    final (kicker, title, line) = switch (action) {
      ReserveAction() => (
        'Your Table',
        venue?.name ?? 'Prime Concepts Detroit',
        venue == null
            ? 'Pick a time that works'
            : '${venue.where} · ${venue.hours}',
      ),
      OrderAction() => ('Carry Out', 'Start an order', 'Ready in about 25 min'),
      EventsAction() => (
        'Coming Up',
        'Nara Nights & The Cut. Socials',
        'Every Friday · Members-only nights',
      ),
      PrivateEventsAction() => (
        'Private Events',
        'Plan it with our events team',
        'Send the details and we take it from there.',
      ),
      GiftCardAction() => (
        'Gift Cards',
        'PCD Gift Card',
        'Good at every restaurant',
      ),
      RsvpAction() => ('Members Only', Socials.title, Socials.when),
      CallAction(:final phone) => ('Call', 'Talk to the team', phone),
    };
    return SizedBox(
      width: MediaQuery.sizeOf(context).width * 0.8,
      child: StripePanel(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              kicker.toUpperCase(),
              style: t.labelS.copyWith(
                fontSize: 10,
                letterSpacing: 2,
                fontWeight: FontWeight.w700,
                color: c.red,
              ),
            ),
            const SizedBox(height: 4),
            Text(title, style: t.titleM.copyWith(fontSize: 16)),
            const SizedBox(height: 2),
            Text(line, style: t.bodyS.copyWith(fontSize: 13, color: c.soft)),
            const SizedBox(height: 10),
            PillButton(
              label: action.label,
              height: 42,
              expand: true,
              onPressed: onTap,
            ),
          ],
        ),
      ),
    );
  }
}
