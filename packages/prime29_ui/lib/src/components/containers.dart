import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/components/buttons.dart';
import 'package:prime29_ui/src/components/feedback.dart';
import 'package:prime29_ui/src/components/pcd.dart';
import 'package:prime29_ui/src/motion/press_scale.dart';
import 'package:prime29_ui/src/motion/rolling_number.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';

/// Screen scaffold on `paper` with responsive horizontal padding. The title
/// is the PCD title ("Checkout.") after a round back button.
class AppScaffold extends StatelessWidget {
  const new({
    required this.body,
    this.title,
    this.actions,
    this.bottomBar,
    this.floating,
    this.padded = true,
    this.leading,
    super.key,
  });

  final String? title;
  final List<Widget>? actions;
  final Widget body;
  final Widget? bottomBar;

  /// Floats above [bottomBar] (e.g. the floating cart bar).
  final Widget? floating;
  final bool padded;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final pad = padded ? context.space.screenPadding(width) : 0.0;
    return Scaffold(
      appBar: title == null && actions == null
          ? null
          : AppBar(
              centerTitle: false,
              toolbarHeight: 64,
              leadingWidth: 64,
              title: title == null ? null : PcdTitle(title!, large: false),
              actions: [
                ...?actions,
                SizedBox(width: context.space.s2),
              ],
              leading:
                  leading ??
                  (Navigator.of(context).canPop()
                      ? Padding(
                          padding: EdgeInsetsDirectional.only(
                            start: context.space.s4,
                          ),
                          child: Center(
                            child: PcdBackButton(
                              onPressed: () => Navigator.of(context).maybePop(),
                            ),
                          ),
                        )
                      : null),
            ),
      body: SafeArea(
        bottom: bottomBar == null,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: context.space.maxContentWidth,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: body,
            ),
          ),
        ),
      ),
      bottomNavigationBar: bottomBar == null && floating == null
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [?floating, ?bottomBar],
            ),
    );
  }
}

/// Bottom primary action area: hairline divider above, 16 padding + safe
/// area. Holds the screen's one primary action.
class StickyBottomBar extends StatelessWidget {
  const new({required this.child, this.leading, super.key});

  final Widget child;

  /// e.g. a quantity stepper beside the CTA.
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.paper,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.all(s.s4),
          child: leading == null
              ? child
              : Row(
                  children: [
                    leading!,
                    SizedBox(width: s.s3),
                    Expanded(child: child),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Section kicker ("YOUR ORDER") with optional trailing action ("See all",
/// "Edit").
class SectionHeader extends StatelessWidget {
  const new({
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Kicker(title),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: context.text.bodyS.copyWith(
                      color: context.tokens.inkMuted,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (actionLabel != null)
          QuietButton(label: actionLabel!, onPressed: onAction),
      ],
    );
  }
}

/// Ink bar above the tab bar: "2 items · View cart · $27.40". Slides up the
/// first time (gentle) and the count bumps with a spring when it changes.
class FloatingCartBar extends StatefulWidget {
  const new({
    required this.itemCount,
    required this.totalCents,
    required this.formatTotal,
    required this.onTap,
    this.cartKey,
    super.key,
  });

  final int itemCount;
  final int totalCents;
  final String Function(int cents) formatTotal;
  final VoidCallback onTap;

  /// Key on the bar so `FlyToCart` can find its position.
  final GlobalKey? cartKey;

  @override
  State<FloatingCartBar> createState() => _FloatingCartBarState();
}

class _FloatingCartBarState extends State<FloatingCartBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bump = AnimationController(vsync: this);

  // Cart badge bump: 1 → 1.18 → 1 (DESIGN.md §6.2 #3).
  late final Animation<double> _bumpScale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1,
        end: 1.18,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1.18,
        end: 1,
      ).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 60,
    ),
  ]).animate(_bump);

  @override
  void didUpdateWidget(FloatingCartBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.itemCount > oldWidget.itemCount && !context.reduceMotion) {
      _bump
        ..duration = context.motion.base.duration
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _bump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    final label = '${widget.itemCount} item${widget.itemCount == 1 ? '' : 's'}';
    return Padding(
      padding: EdgeInsets.fromLTRB(s.s4, 0, s.s4, s.s3),
      child: Semantics(
        button: true,
        label: '$label, view cart, ${widget.formatTotal(widget.totalCents)}',
        excludeSemantics: true,
        child: PressScale(
          child: Material(
            key: widget.cartKey,
            color: c.ink,
            borderRadius: context.radius.rM,
            elevation: 0,
            child: InkWell(
              borderRadius: context.radius.rM,
              onTap: widget.onTap,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: context.radius.rM,
                  boxShadow: context.elevation.e1,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: s.buttonHeight),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: s.s4,
                      vertical: s.s2,
                    ),
                    child: Row(
                      children: [
                        ScaleTransition(
                          scale: _bumpScale,
                          child: Prime29Badge(count: widget.itemCount),
                        ),
                        SizedBox(width: s.s3),
                        Expanded(
                          child: Text(
                            'View cart',
                            style: context.text.label.copyWith(color: c.onInk),
                          ),
                        ),
                        RollingNumber(
                          value: widget.totalCents,
                          format: widget.formatTotal,
                          style: context.text.price.copyWith(color: c.onInk),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet: drag handle, `rL` top corners, max 92% height.
Future<T?> showPrime29Sheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  double maxHeightFactor = 0.92,
  bool expand = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * maxHeightFactor,
      maxWidth: 720,
    ),
    builder: (context) => expand
        ? SizedBox(
            height: MediaQuery.sizeOf(context).height * maxHeightFactor,
            child: builder(context),
          )
        : builder(context),
  );
}

/// The rare dialog: only for destructive confirmations. Returns true when
/// the user confirms.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Keep it',
  bool destructive = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actionsPadding: EdgeInsets.all(context.space.s4),
      actions: [
        QuietButton(
          label: cancelLabel,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        SizedBox(width: context.space.s2),
        QuietButton(
          label: confirmLabel,
          color: destructive ? context.tokens.chili : null,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    ),
  );
  return result ?? false;
}
