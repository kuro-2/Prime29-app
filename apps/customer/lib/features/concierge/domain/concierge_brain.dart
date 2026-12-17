import 'package:customer/features/pcd/domain/pcd_content.dart';

/// Where a concierge answer can take you.
sealed class ConciergeAction {
  const new(this.label);

  final String label;
}

class ReserveAction extends ConciergeAction {
  const new(this.venueId) : super('Book a table');

  final String venueId;
}

class OrderAction extends ConciergeAction {
  const new() : super('Start an order');
}

class EventsAction extends ConciergeAction {
  const new() : super('See events');
}

class PrivateEventsAction extends ConciergeAction {
  const new() : super('Plan a private event');
}

class GiftCardAction extends ConciergeAction {
  const new() : super('Send a gift card');
}

class RsvpAction extends ConciergeAction {
  const new() : super('RSVP');
}

class CallAction extends ConciergeAction {
  const new(this.phone) : super('Call');

  final String phone;
}

class ConciergeReply {
  const new(this.text, {this.action});

  final String text;
  final ConciergeAction? action;
}

/// Suggestions under the composer.
const List<String> conciergeStarters = [
  'Where should we go after the Red Wings game?',
  'Plan a date night this Friday',
  'Book Nara for 4 at 8',
  'What’s good at Sexy Steak?',
  'Plan a birthday dinner for 12',
  'Send a gift card',
];

/// Prima, the PCD concierge, answering offline from what the app knows
/// about each restaurant. Short, warm, confident; never invents venues.
abstract final class ConciergeBrain {
  static String greeting(String? firstName, DateTime now) {
    final part = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    final who = firstName == null || firstName.isEmpty ? '' : ', $firstName';
    return '$part$who. What can I set up for you tonight?';
  }

  static Venue? _venueIn(String t) {
    for (final v in venues) {
      if (t.contains(v.name.toLowerCase())) return v;
    }
    for (final v in venues) {
      if (v.keywords.any(t.contains)) return v;
    }
    return null;
  }

  static bool _any(String t, List<String> words) => words.any(t.contains);

  static ConciergeReply reply(String message) {
    final t = message.toLowerCase().trim();
    if (t.isEmpty) {
      return const ConciergeReply('Tell me what you’re in the mood for.');
    }

    if (_any(t, [
      'red wings',
      'pistons',
      'game',
      'arena',
      'concert',
      'fox theatre',
      'ford field',
      'comerica',
    ])) {
      final v = venueById('sexy');
      return ConciergeReply(
        'Say less: Sexy Steak. It’s ${v.where}, a short ride from the arena. '
        'Go for ${v.picks}. Kitchen’s open ${v.hours}.',
        action: ReserveAction(v.id),
      );
    }
    if (_any(t, [
      'private event',
      'buyout',
      'corporate',
      'wedding',
      'rehearsal',
      'party for',
      'for 12',
      'for 20',
      'for 30',
      'birthday dinner for',
      'holiday party',
    ])) {
      return const ConciergeReply(
        'For a group that size, our events team is the move. Castle Hall '
        'takes up to 250, Wabeek up to 400, and every restaurant has a '
        'private room. Tell them the date and headcount and they’ll handle '
        'the rest.',
        action: PrivateEventsAction(),
      );
    }
    if (_any(t, ['gift'])) {
      return const ConciergeReply(
        'A PCD gift card works at every one of our restaurants, for dining, '
        'carry out and delivery. Send it from Order › Gift Card.',
        action: GiftCardAction(),
      );
    }
    if (_any(t, ['socials', 'members night', 'members only'])) {
      return const ConciergeReply(
        '${Socials.title} Vol. 01 is ${Socials.when}, ${Socials.whereLine1}. '
        '${Socials.dress}. RSVP closes ${Socials.closes}.',
        action: RsvpAction(),
      );
    }
    if (_any(t, ['date', 'anniversary', 'romantic', 'jazz'])) {
      final v = venueById('prime29');
      return ConciergeReply(
        'Date night: Prime29. Jazz Fridays from 8, a booth by the fireplace, '
        'and ${v.picks}. Want me to hold a table?',
        action: ReserveAction(v.id),
      );
    }
    if (_any(t, ['tonight', 'event', 'happening', 'this week', 'friday'])) {
      return const ConciergeReply(
        'This week: Nara Nights every Friday in the sushi lounge until '
        'midnight, Ladies Night Thursdays at Aurora, and the Prime29 Wine '
        'Series on Feb 11.',
        action: EventsAction(),
      );
    }

    final venue = _venueIn(t);
    if (venue != null) {
      if (venue.comingSoon) {
        return ConciergeReply(
          '${venue.name} opens in 2027 ${venue.where}. Tap Notify Me on '
          'Reserve and you’ll be first to know.',
        );
      }
      if (_any(t, ['hour', 'open', 'close', 'late'])) {
        return ConciergeReply(
          '${venue.short} is open ${venue.hours}.',
          action: ReserveAction(venue.id),
        );
      }
      if (_any(t, ['where', 'address', 'park', 'direction', 'located'])) {
        return ConciergeReply(
          '${venue.name} is ${venue.where}: ${venue.address}.',
          action: ReserveAction(venue.id),
        );
      }
      if (_any(t, ['wear', 'dress', 'attire'])) {
        return ConciergeReply('Dress code at ${venue.short}: ${venue.dress}.');
      }
      if (_any(t, ['phone', 'call', 'number'])) {
        return ConciergeReply(
          'You can reach ${venue.short} at ${venue.phone}.',
          action: CallAction(venue.phone),
        );
      }
      if (_any(t, ['order', 'deliver', 'pickup', 'pick up', 'carry'])) {
        return ConciergeReply(
          'Easy. Start a carry out or delivery order from ${venue.short} '
          'and I’ll have it moving.',
          action: const OrderAction(),
        );
      }
      if (_any(t, ['book', 'reserve', 'table', ' for ', 'tonight'])) {
        return ConciergeReply(
          'Locked in on ${venue.short}. Pick the date, guests and time and '
          'it’s yours. ${venue.vibe}',
          action: ReserveAction(venue.id),
        );
      }
      return ConciergeReply(
        '${venue.vibe} Order ${venue.picks}.',
        action: ReserveAction(venue.id),
      );
    }

    if (_any(t, [
      'chef',
      'pick',
      'recommend',
      'good',
      'best',
      'hungry',
      'crav',
    ])) {
      return const ConciergeReply(
        'Chef’s picks tonight: the 16 oz Ribeye au Poivre at Prime29, the '
        'Red Dragon roll at Nara, and Pasta Carbone at Aurora. Want it '
        'delivered or a table?',
        action: OrderAction(),
      );
    }
    if (_any(t, ['low-carb', 'low carb', 'keto', 'protein'])) {
      return const ConciergeReply(
        'Low-carb: a steak and Grilled Asparagus from Prime29, or sashimi '
        'and the Protein Roll at Nara. Turn on Macros in your profile to see '
        'the numbers as you order.',
        action: OrderAction(),
      );
    }
    if (_any(t, [
      'allerg',
      'gluten',
      'vegan',
      'vegetarian',
      'dairy',
      'nut',
      'shellfish',
      'halal',
    ])) {
      return const ConciergeReply(
        'Noted. Add it under Dietary needs in your profile and the kitchen '
        'and your server will see it every visit. Prime29 and Sexy Steak '
        'serve certified halal beef.',
      );
    }
    if (_any(t, ['dinner for', 'family', 'kids'])) {
      return const ConciergeReply(
        'Dinner for the family: hibachi at Nara is the show, or a Prime29 '
        'spread for carry out. Table or takeout?',
        action: OrderAction(),
      );
    }
    if (_any(t, ['order', 'deliver', 'pickup', 'carry out', 'takeout'])) {
      return const ConciergeReply(
        'Pick a restaurant on Order and I’ll keep it simple: carry out, '
        'delivery, ASAP or scheduled.',
        action: OrderAction(),
      );
    }
    if (_any(t, ['book', 'reserve', 'table'])) {
      return const ConciergeReply(
        'Where to? Prime29 for steak, Sexy Steak downtown, Aurora for '
        'Italian, or Nara for sushi and hibachi.',
        action: ReserveAction('prime29'),
      );
    }
    if (_any(t, ['point', 'cut', 'member', 'credit', 'reward'])) {
      return const ConciergeReply(
        'You earn 1 point per dollar at every PCD restaurant. The Cut is '
        r'invite-only: 10% off food, priority seating, and a $250 credit '
        'for every 2,500 points.',
      );
    }
    if (_any(t, ['thank', 'thanks', 'perfect', 'great'])) {
      return const ConciergeReply('Anytime. Enjoy your night.');
    }
    return const ConciergeReply(
      'I can book a table, build an order, plan a private event or tell '
      'you what’s on this week. Where should we start?',
    );
  }
}
