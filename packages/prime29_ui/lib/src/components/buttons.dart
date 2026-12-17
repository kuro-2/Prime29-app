import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/motion/press_scale.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';
import 'package:prime29_ui/src/tokens/motion.dart';

/// Primary call to action: light pill with dark caps, 54 h, full width
/// (DESIGN.md §7). Loading replaces the label with a spinner and keeps the
/// width. [trailing] shows a price after a middle dot:
/// "Add to cart · $18.49".
class PrimaryButton extends StatelessWidget {
  const new({
    required this.label,
    required this.onPressed,
    this.trailing,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.haptic = true,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Usually a price. Rendered with tabular figures.
  final String? trailing;
  final IconData? icon;
  final bool loading;
  final bool expand;

  /// Medium haptic on press (add to cart, place order).
  final bool haptic;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final enabled = onPressed != null && !loading;
    final fg = enabled ? c.onTomato : c.inkSubtle;
    final content = loading
        ? SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: c.onTomato,
            ),
          )
        : _Label(
            label: label,
            trailing: trailing,
            icon: icon,
            style: t.caps.copyWith(color: fg, letterSpacing: 2),
            priceStyle: t.caps.copyWith(color: fg, letterSpacing: 1),
            upper: true,
          );
    final button = FilledButton(
      onPressed: enabled
          ? () {
              if (haptic) Prime29Haptics.medium();
              onPressed!();
            }
          : null,
      style:
          FilledButton.styleFrom(
            backgroundColor: loading ? c.tomato : null,
            minimumSize: Size(
              expand ? double.infinity : context.space.touchTarget,
              context.space.buttonHeight,
            ),
            padding: EdgeInsets.symmetric(horizontal: context.space.s5),
          ).copyWith(
            overlayColor: WidgetStatePropertyAll(
              c.tomatoPressed.withValues(alpha: 0.4),
            ),
          ),
      child: content,
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: PressScale(enabled: enabled, child: button),
    );
  }
}

/// Ghost pill: transparent, 1 px border, light caps.
class SecondaryButton extends StatelessWidget {
  const new({
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = true,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return PressScale(
      enabled: onPressed != null,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: Size(
            expand ? double.infinity : context.space.touchTarget,
            context.space.buttonHeight,
          ),
          backgroundColor: Colors.transparent,
          side: BorderSide(color: onPressed == null ? c.line : c.lineStrong),
        ),
        child: _Label(
          label: label,
          icon: icon,
          upper: true,
          style: context.text.caps.copyWith(
            letterSpacing: 2,
            color: onPressed == null ? c.inkSubtle : c.ink,
          ),
        ),
      ),
    );
  }
}

/// Text-only button, underlined while pressed.
class QuietButton extends StatefulWidget {
  const new({
    required this.label,
    required this.onPressed,
    this.color,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  State<QuietButton> createState() => _QuietButtonState();
}

class _QuietButtonState extends State<QuietButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final color = widget.onPressed == null
        ? c.inkSubtle
        : (widget.color ?? c.ink);
    return Semantics(
      button: true,
      enabled: widget.onPressed != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onPressed,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: context.space.touchTarget,
            minWidth: context.space.touchTarget,
          ),
          child: Center(
            widthFactor: 1,
            child: Text(
              widget.label,
              style: context.text.label.copyWith(
                color: color,
                decoration: _pressed ? TextDecoration.underline : null,
                decorationColor: color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 48 px round button: blush fill, accent icon.
class Prime29IconButton extends StatelessWidget {
  const new({
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.background,
    this.foreground,
    super.key,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final size = context.space.touchTarget;
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: PressScale(
        enabled: onPressed != null,
        child: Material(
          color: background ?? Colors.transparent,
          shape: CircleBorder(
            side: background == null
                ? BorderSide(color: c.lineStrong)
                : BorderSide.none,
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox.square(
              dimension: size,
              child: Icon(
                icon,
                size: 20,
                color: onPressed == null ? c.inkSubtle : (foreground ?? c.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// `chili` text/outline, for destructive merchant actions.
class DestructiveButton extends StatelessWidget {
  const new({
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = true,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return PressScale(
      enabled: onPressed != null,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: c.chili,
          minimumSize: Size(
            expand ? double.infinity : context.space.touchTarget,
            context.space.buttonHeight,
          ),
          side: BorderSide(color: onPressed == null ? c.line : c.chili),
        ),
        child: _Label(
          label: label,
          icon: icon,
          style: context.text.label.copyWith(
            color: onPressed == null ? c.inkSubtle : c.chili,
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const new({
    required this.label,
    required this.style,
    this.trailing,
    this.icon,
    this.priceStyle,
    this.upper = false,
  });

  /// Caps per the design ("PLACE ORDER · $52.31").
  final bool upper;
  final String label;
  final String? trailing;
  final IconData? icon;
  final TextStyle style;
  final TextStyle? priceStyle;

  @override
  Widget build(BuildContext context) {
    // Wraps instead of clipping at large text sizes (DESIGN.md §2).
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: context.space.s2,
      children: [
        if (icon != null) Icon(icon, size: 20, color: style.color),
        Text(
          upper ? label.toUpperCase() : label,
          style: style,
          textAlign: TextAlign.center,
        ),
        if (trailing != null) ...[
          Text('·', style: style),
          Text(trailing!, style: priceStyle ?? style),
        ],
      ],
    );
  }
}
