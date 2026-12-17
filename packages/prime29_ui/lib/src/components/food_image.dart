import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/icons/prime29_icons.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';
import 'package:prime29_ui/src/tokens/typography.dart';

/// Food photo: `BoxFit.cover`, rounded, dark placeholder with a 200 ms
/// fade-in. With no URL (or on error) shows a quiet plate mark on the card
/// colour — never a broken icon (DESIGN.md §5).
class FoodImage extends StatelessWidget {
  const new({
    required this.url,
    required this.fallbackLabel,
    this.aspectRatio = 4 / 3,
    this.borderRadius,
    this.semanticLabel,
    this.heroTag,
    super.key,
  });

  final String? url;

  /// Name used for the placeholder initial.
  final String fallbackLabel;

  /// Width / height; 0 or less fills the parent (e.g. a collapsing header).
  final double aspectRatio;
  final BorderRadius? borderRadius;

  /// Null = decorative (excluded from screen readers).
  final String? semanticLabel;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
      ),
      child: LayoutBuilder(
        builder: (context, box) => Center(
          child: Icon(
            Prime29Icons.food,
            size: (box.biggest.shortestSide * 0.34).clamp(16, 48),
            color: c.inkSubtle,
          ),
        ),
      ),
    );
    final sunken = ColoredBox(color: c.surfaceSunken);
    Widget image = url == null || url!.isEmpty
        ? placeholder
        : LayoutBuilder(
            // Decode at the size we draw, not the photo's full resolution
            // (keeps long menus smooth and memory low).
            builder: (context, box) => CachedNetworkImage(
              imageUrl: url!,
              fit: BoxFit.cover,
              memCacheWidth: decodeWidth(
                box.maxWidth,
                MediaQuery.devicePixelRatioOf(context),
              ),
              fadeInDuration: context.reduceMotion
                  ? Duration.zero
                  : context.motion.imageFade,
              placeholder: (_, _) => sunken,
              errorWidget: (_, _, _) => placeholder,
            ),
          );
    image = ClipRRect(
      borderRadius: borderRadius ?? context.radius.rM,
      child: aspectRatio <= 0
          ? SizedBox.expand(child: image)
          : AspectRatio(aspectRatio: aspectRatio, child: image),
    );
    if (heroTag != null) image = Hero(tag: heroTag!, child: image);
    return semanticLabel == null
        ? ExcludeSemantics(child: image)
        : Semantics(image: true, label: semanticLabel, child: image);
  }
}

/// Restaurant logo in a 48 px circle with a 1 px `line` ring.
class LogoAvatar extends StatelessWidget {
  const new({
    required this.url,
    required this.name,
    this.size = 48,
    this.ringColor,
    super.key,
  });

  final String? url;
  final String name;
  final double size;
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: c.surface,
        border: Border.all(color: ringColor ?? c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null || url!.isEmpty
          ? Center(
              child: Text(
                name.isEmpty ? '' : name.characters.first.toUpperCase(),
                style: TextStyle(
                  fontFamily: Prime29Fonts.display,
                  package: Prime29Fonts.package,
                  fontSize: size * 0.45,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
            )
          : CachedNetworkImage(
              imageUrl: url!,
              fit: BoxFit.cover,
              memCacheWidth: decodeWidth(
                size,
                MediaQuery.devicePixelRatioOf(context),
              ),
            ),
    );
  }
}

/// Pixel width to decode an image drawn [logicalWidth] wide, or null when
/// the width is unbounded (then the full image is decoded).
int? decodeWidth(double logicalWidth, double devicePixelRatio) {
  if (!logicalWidth.isFinite || logicalWidth <= 0) return null;
  return (logicalWidth * devicePixelRatio).ceil();
}
