import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// What Pip is saying right now. One line at a time, under 70 characters
/// (DESIGN.md "Mascot"). `beat` bumps on every add so Pip jumps.
class PipLine {
  const new(this.text, {this.mood = PipMood.happy, this.beat = 0});

  final String text;
  final PipMood mood;
  final int beat;
}

/// Pip's line, shared by every customer screen with a Pip stage.
class PipController extends Notifier<PipLine?> {
  @override
  PipLine? build() => null;

  /// Pip reacts to an item going into the bag.
  void celebrate(String itemName) {
    final beat = (state?.beat ?? 0) + 1;
    final lines = [
      'Nice pick! $itemName is in the bag.',
      'Ooh, $itemName. Great choice!',
      'Bagged it! Anything else?',
    ];
    state = PipLine(
      _clip(lines[beat % lines.length]),
      mood: PipMood.excited,
      beat: beat,
    );
  }

  /// Back to the screen's default line.
  void reset() => state = null;

  static String _clip(String s) =>
      s.length <= 70 ? s : '${s.substring(0, 67)}...';
}

final pipControllerProvider = NotifierProvider<PipController, PipLine?>(
  PipController.new,
);
