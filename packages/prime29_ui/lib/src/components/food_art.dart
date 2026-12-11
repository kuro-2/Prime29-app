// SVG markup is split across adjacent string literals on purpose.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';

/// Illustrated food from the design system, drawn in code until the
/// restaurant supplies photos. Always decorative (no semantics).
enum FoodKind { burger, chicken, fries, shake, pizza, taco }

/// Picks an illustration from an item or category name.
FoodKind foodKindFor(String text) {
  final t = text.toLowerCase();
  bool has(List<String> words) => words.any(t.contains);
  if (has(['pizza', 'pie', 'calzone', 'margherita', 'pepperoni', 'knot'])) {
    return FoodKind.pizza;
  }
  if (has([
    'taco',
    'burrito',
    'quesadilla',
    'nacho',
    'mexican',
    'bowl',
    'chip',
    'guac',
    'salsa',
    'elote',
    'churro',
  ])) {
    return FoodKind.taco;
  }
  if (has(['chicken', 'tender', 'wing', 'nugget', 'sandwich'])) {
    return FoodKind.chicken;
  }
  if (has(['fries', 'fry', 'side', 'tots', 'onion ring', 'salad'])) {
    return FoodKind.fries;
  }
  if (has([
    'shake',
    'drink',
    'soda',
    'coke',
    'lemonade',
    'tea',
    'coffee',
    'water',
    'horchata',
    'dessert',
    'cookie',
    'cannoli',
    'sundae',
  ])) {
    return FoodKind.shake;
  }
  return FoodKind.burger;
}

/// One food illustration at [size] logical pixels.
class FoodArt extends StatelessWidget {
  const new(this.kind, {this.size = 96, super.key});

  final FoodKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final svg = _svg[kind]!.replaceAll('#c2107a', _hex(c.magenta));
    return ExcludeSemantics(
      child: SvgPicture.string(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 120">'
        '$svg</svg>',
        width: size,
        height: size,
      ),
    );
  }
}

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

// The first four are the design system's own artwork, unchanged.
const _svg = <FoodKind, String>{
  FoodKind.burger:
      '<ellipse cx="60" cy="101" rx="46" ry="7" fill="#000" opacity=".13"/>'
      '<path d="M17 52C17 28 36 17 60 17s43 11 43 35z" fill="#e8962e"/>'
      '<path d="M28 36q12-13 32-13" fill="none" stroke="#ffd08a" '
      'stroke-width="5" stroke-linecap="round"/><g fill="#fff1cf">'
      '<ellipse cx="48" cy="34" rx="3" ry="1.8"/>'
      '<ellipse cx="66" cy="28" rx="3" ry="1.8"/>'
      '<ellipse cx="80" cy="39" rx="3" ry="1.8"/></g>'
      '<path d="M14 56q8-8 15 0t16 0 15 0 15 0 16 0 15 0l-3 8H17z" '
      'fill="#5da52f"/>'
      '<rect x="18" y="61" width="84" height="8" rx="4" fill="#d8352a"/>'
      '<rect x="15" y="69" width="90" height="14" rx="7" fill="#6b3319"/>'
      '<path d="M20 68h80l-9 8-8-5-9 12-9-13H38l-9 7z" fill="#ffc22e"/>'
      '<path d="M18 83h84q-2 15-18 15H36q-16 0-18-15z" fill="#dd8a27"/>',
  FoodKind.chicken:
      '<ellipse cx="60" cy="101" rx="46" ry="7" fill="#000" opacity=".13"/>'
      '<path d="M19 50C19 27 38 18 60 18s41 9 41 32z" fill="#eaa23c"/>'
      '<path d="M30 35q11-11 30-11" fill="none" stroke="#ffd795" '
      'stroke-width="5" stroke-linecap="round"/>'
      '<path d="M13 63l8-9 10 5 9-7 11 6 11-6 11 6 10-5 9 7 12-3 3 12-9 10'
      '-12-3-9 8-12-5-11 7-11-6-12 4-8-8-9-3z" fill="#c9781f"/>'
      '<g fill="#eaa94a"><circle cx="30" cy="68" r="5"/>'
      '<circle cx="52" cy="65" r="6"/><circle cx="76" cy="69" r="5"/>'
      '<circle cx="93" cy="65" r="4"/></g>'
      '<path d="M18 76q9-6 17 1t17 0 17 0 17 0 16-1l-3 8H21z" '
      'fill="#6cb33a"/>'
      '<path d="M19 83h82q-2 16-18 16H37q-16 0-18-16z" fill="#dd8f2d"/>',
  FoodKind.fries:
      '<ellipse cx="60" cy="108" rx="32" ry="6" fill="#000" opacity=".13"/>'
      '<g fill="#ffc933" stroke="#d99a12" stroke-width="1.5">'
      '<path d="M32 22l10-2 8 50-10 2z"/><path d="M47 12h10v56H47z"/>'
      '<path d="M62 18l10 2-8 50-10-2z"/><path d="M76 14l10 4-16 52-9-3z"/>'
      '<path d="M28 40l8-6 18 34-8 5z"/><path d="M88 32l7 7-24 33-7-5z"/>'
      '</g><path d="M28 55q32 18 64 0l-9 50q-1 5-6 5H43q-5 0-6-5z" '
      'fill="#c2107a"/><path d="M36 70q24 11 48 0l-2 11q-22 10-44 0z" '
      'fill="#fff" opacity=".9"/>',
  FoodKind.shake:
      '<ellipse cx="60" cy="109" rx="28" ry="5" fill="#000" opacity=".13"/>'
      '<path d="M68 36L80 6h9L78 37z" fill="#c2107a"/>'
      '<path d="M34 46h52l-8 58q-1 5-6 5H48q-5 0-6-5z" fill="#f6dfae"/>'
      '<path d="M40 52l7 52" stroke="#fff" stroke-width="5" opacity=".7" '
      'stroke-linecap="round"/>'
      '<path d="M37 66h46l-3 22H40z" fill="#c2107a"/>'
      '<rect x="29" y="40" width="62" height="9" rx="4.5" fill="#e9d3e0"/>'
      '<path d="M34 40q-2-14 13-14 3-13 17-9 13-3 13 9 13 1 9 14z" '
      'fill="#fff6e4" stroke="#eed9b4" stroke-width="2"/>'
      '<circle cx="55" cy="16" r="7" fill="#d1203a"/>',
  // Same flat style, for the pizza and Mexican kitchens.
  FoodKind.pizza:
      '<ellipse cx="60" cy="106" rx="40" ry="6" fill="#000" opacity=".13"/>'
      '<path d="M18 30q42-22 84 0L62 104q-2 4-4 0z" fill="#ffc94a"/>'
      '<path d="M14 26q46-26 92 0l-4 9q-42-22-84 0z" fill="#dd8a27"/>'
      '<path d="M22 37q38-18 76 0" fill="none" stroke="#e8962e" '
      'stroke-width="3" opacity=".6"/>'
      '<g fill="#d8352a"><circle cx="46" cy="48" r="8"/>'
      '<circle cx="72" cy="50" r="7"/><circle cx="58" cy="72" r="7"/>'
      '<circle cx="60" cy="92" r="4"/></g>'
      '<g fill="#5da52f"><path d="M38 64q4-6 8 0q-4 4-8 0z"/>'
      '<path d="M72 66q4-6 8 0q-4 4-8 0z"/><path d="M56 56q4-5 8 0q-4 4-8 0z"/>'
      '</g><g fill="#fff1cf" opacity=".9"><circle cx="58" cy="44" r="2.5"/>'
      '<circle cx="50" cy="62" r="2"/><circle cx="68" cy="82" r="2"/></g>',
  FoodKind.taco:
      '<ellipse cx="60" cy="102" rx="46" ry="7" fill="#000" opacity=".13"/>'
      '<path d="M14 92q4-58 46-58t46 58z" fill="#f2c14e"/>'
      '<path d="M22 86q6-42 38-42t38 42" fill="none" stroke="#e8a83a" '
      'stroke-width="3"/>'
      '<path d="M20 60q8-14 16-6 6-12 16-4 8-10 16-2 8-8 16 2 8-4 14 8l-4 8'
      'H24z" fill="#5da52f"/>'
      '<g fill="#d8352a"><circle cx="38" cy="58" r="5"/>'
      '<circle cx="62" cy="52" r="5"/><circle cx="84" cy="60" r="5"/></g>'
      '<path d="M24 66h72l-4 10H28z" fill="#6b3319"/>'
      '<g fill="#fff6e4"><rect x="34" y="62" width="8" height="4" rx="2"/>'
      '<rect x="56" y="60" width="8" height="4" rx="2"/>'
      '<rect x="76" y="63" width="8" height="4" rx="2"/></g>'
      '<path d="M14 92q4-58 46-58" fill="none" stroke="#dd8a27" '
      'stroke-width="5" stroke-linecap="round"/>',
};
