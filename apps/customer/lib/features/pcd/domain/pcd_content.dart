/// Editorial content of the Prime Concepts Detroit app, taken from the
/// design project ("Prime Concepts Detroit App"). Ordering data (menus,
/// prices, stock) never lives here: it comes from Supabase.
library;

/// Bundled media folder.
const String pcdMedia = 'assets/pcd';

String pcdAsset(String file) => '$pcdMedia/$file';

/// A PCD restaurant, for reservations, the reel and the concierge.
class Venue {
  const new({
    required this.id,
    required this.name,
    required this.short,
    required this.type,
    required this.category,
    required this.image,
    required this.address,
    required this.where,
    required this.phone,
    required this.hours,
    required this.dress,
    required this.vibe,
    required this.picks,
    this.comingSoon = false,
    this.keywords = const [],
  });

  final String id;
  final String name;
  final String short;

  /// "Steakhouse", "Sushi & Hibachi".
  final String type;

  /// Reserve filter: Steak, Italian, Sushi, Bar.
  final String category;
  final String image;
  final String address;
  final String where;
  final String phone;
  final String hours;
  final String dress;
  final String vibe;
  final String picks;
  final bool comingSoon;

  /// Words that mean this venue in a concierge message.
  final List<String> keywords;

  String get perk => comingSoon
      ? 'Coming 2027 · Walled Lake'
      : 'The Cut: 10% off food · earn points';
}

const List<Venue> venues = [
  Venue(
    id: 'prime29',
    name: 'Prime29 Steakhouse',
    short: 'Prime29',
    type: 'Steakhouse',
    category: 'Steak',
    image: 'assets/pcd/venue_prime29.jpg',
    address: '6545 Orchard Lake Rd, West Bloomfield, MI 48322',
    where: 'at the Shops at Old Orchard, Maple & Orchard Lake',
    phone: '(248) 737-7463',
    hours: 'Mon & Sun 4–9 PM · Tue–Thu 4–10 PM · Fri–Sat 4–11 PM',
    dress: 'Business casual',
    vibe:
        'Aged to perfection since 2012: USDA Prime, certified halal and '
        'grass-fed steaks, an oyster and cold bar, live music Thursdays and '
        'jazz Fridays from 8 PM, and a covered patio with a 360° fireplace.',
    picks:
        'the Seafood Tower or Beef Tartare to start, then the 16 oz Ribeye '
        'au Poivre or Filet Oscar, with Truffle Fries and Mac & Cheese',
    keywords: ['prime29', 'prime 29', 'p29', 'prime'],
  ),
  Venue(
    id: 'sexy',
    name: 'Sexy Steak',
    short: 'Sexy Steak',
    type: 'Steakhouse',
    category: 'Steak',
    image: 'assets/pcd/venue_sexy.jpg',
    address: '1942 Grand River Ave, Detroit, MI 48226',
    where:
        'inside the historic GAR Building at Grand River & Adams, by Grand '
        'Circus Park',
    phone: '(313) 403-1000',
    hours: 'Sun–Thu 5–10 PM · Fri–Sat 5–11 PM',
    dress: 'Business casual',
    vibe:
        'Downtown’s Italian steakhouse, with prime & halal-certified beef, an '
        'oyster bar and fresh pasta. Valet parking.',
    picks:
        'Steak Tartare, Wagyu Meatballs, the 16 oz Prime Ribeye and the '
        'Fried Oreos',
    keywords: ['sexy', 'downtown', 'red wings', 'pistons', 'fox', 'arena'],
  ),
  Venue(
    id: 'aurora',
    name: 'Aurora Italiana',
    short: 'Aurora',
    type: 'Italian',
    category: 'Italian',
    image: 'assets/pcd/venue_aurora.jpg',
    address: '6199 Orchard Lake Rd, West Bloomfield, MI 48322',
    where: 'on Orchard Lake Rd, just north of Maple',
    phone: '(248) 782-3000',
    hours: 'Mon–Thu 4–11 PM · Fri–Sat 4 PM–12 AM · Sun 4–10 PM',
    dress: 'Smart casual',
    vibe: 'Coastal Italian with the Capri Room, a lounge and a patio.',
    picks:
        'Burrata al Pesto, Pasta Carbone, Frutti di Mare and an Aurora Old '
        'Fashioned',
    keywords: ['aurora', 'italian', 'pasta', 'union lake', 'commerce'],
  ),
  Venue(
    id: 'nara',
    name: 'Nara Sushi & Hibachi Steakhouse',
    short: 'Nara',
    type: 'Sushi & Hibachi',
    category: 'Sushi',
    image: 'assets/pcd/venue_nara.jpg',
    address: '5656 W Maple Rd, West Bloomfield, MI 48322',
    where: 'on Maple at Orchard Lake',
    phone: '(248) 847-0000',
    hours: 'Mon–Thu 4–10 PM · Fri–Sat 4 PM–12 AM · Sun 3–10 PM',
    dress: 'Business casual',
    vibe:
        'Hibachi tables with a show, a sushi lounge with a DJ booth, and Nara '
        'Nights every Friday.',
    picks:
        'the Red Dragon and NARA 101 rolls, Wagyu Beef Sliders and a Bang '
        'Bang Martini',
    keywords: ['nara', 'sushi', 'hibachi'],
  ),
  Venue(
    id: 'stolis',
    name: 'Stoli’s Tavern',
    short: 'Stoli’s',
    type: 'Tavern',
    category: 'Bar',
    image: 'assets/pcd/venue_stolis.jpg',
    address: '6203 Orchard Lake Rd, West Bloomfield, MI',
    where: 'on Orchard Lake Rd',
    phone: 'Opening soon',
    hours: 'Mon–Thu 11 AM–10 PM · Fri–Sat 11 AM–1 AM · Sun 11 AM–9 PM',
    dress: 'Come as you are',
    vibe:
        'Our neighborhood tavern: pool tables, darts, trivia on Tuesdays and '
        'a late-night 13th Hour menu.',
    picks:
        'the Double Smashed Burger, Phil’s Reuben and the Filet Mignon Bites',
    keywords: ['stoli', 'tavern', 'burger', 'trivia', 'pool'],
  ),
  Venue(
    id: 'boathouse',
    name: 'The Boat House',
    short: 'The Boat House',
    type: 'Kitchen & Bar · Walled Lake',
    category: 'Bar',
    image: 'assets/pcd/venue_boathouse.jpg',
    address: 'Walled Lake, MI',
    where: 'on the shores of Walled Lake',
    phone: 'Coming 2027',
    hours: 'Opening 2027',
    dress: 'Casual',
    vibe: 'A kitchen, bar & café on Walled Lake, opening 2027.',
    picks: '',
    comingSoon: true,
    keywords: ['boat house', 'walled lake'],
  ),
];

Venue venueById(String id) => venues.firstWhere((v) => v.id == id);

/// Reserve filter chips.
const List<String> venueCategories = [
  'All',
  'Steak',
  'Italian',
  'Sushi',
  'Bar',
];

/// One slide of the home reel.
class ReelSlide {
  const new({
    required this.venueId,
    required this.poster,
    required this.label,
    this.video,
    this.seconds = 6,
  });

  final String venueId;
  final String poster;
  final String? video;
  final String label;
  final int seconds;
}

const List<ReelSlide> reel = [
  ReelSlide(
    venueId: 'prime29',
    poster: 'assets/pcd/reel_prime29.jpg',
    video: 'assets/pcd/reel_prime29.mp4',
    label: 'Steak on the grill and plated at Prime29 Steakhouse',
    seconds: 10,
  ),
  ReelSlide(
    venueId: 'sexy',
    poster: 'assets/pcd/reel_sexy.jpg',
    video: 'assets/pcd/reel_sexy.mp4',
    label: 'Australian Wagyu tomahawk at Sexy Steak',
  ),
  ReelSlide(
    venueId: 'aurora',
    poster: 'assets/pcd/reel_aurora.jpg',
    video: 'assets/pcd/reel_aurora.mp4',
    label: 'The kitchen and menu at Aurora Italiana',
  ),
  ReelSlide(
    venueId: 'nara',
    poster: 'assets/pcd/reel_nara.jpg',
    label: 'Hibachi fire show at Nara Sushi & Hibachi Steakhouse',
  ),
];

/// An event on Reserve › Events.
class PcdEvent {
  const new({
    required this.id,
    required this.kicker,
    required this.title,
    required this.place,
    required this.image,
    this.venueId,
    this.membersOnly = false,
    this.thisWeek = false,
    this.featured = false,
  });

  final String id;
  final String kicker;
  final String title;
  final String place;
  final String image;

  /// Reserving a table here books this venue.
  final String? venueId;
  final bool membersOnly;
  final bool thisWeek;

  /// Shown as the large card.
  final bool featured;
}

const List<PcdEvent> events = [
  PcdEvent(
    id: 'nara-nights',
    kicker: 'Every Friday',
    title: 'Nara Nights',
    place: 'Nara Sushi & Hibachi Steakhouse',
    image: 'assets/pcd/event_nara_nights.jpg',
    venueId: 'nara',
    thisWeek: true,
    featured: true,
  ),
  PcdEvent(
    id: 'wine-series',
    kicker: 'Thu, Feb 11 · 7:00 PM',
    title: 'Prime29 Wine Series Dinner',
    place: 'Prime29 Steakhouse',
    image: 'assets/pcd/event_wine.jpg',
    venueId: 'prime29',
  ),
  PcdEvent(
    id: 'socials-01',
    kicker: 'Members Only · Fri, Jan 15',
    title: 'The Cut. Socials · Vol. 01',
    place: 'Sexy Steak, second floor',
    image: 'assets/pcd/event_socials.jpg',
    membersOnly: true,
  ),
];

/// The members' social (RSVP page).
abstract final class Socials {
  static const title = 'The Cut. Socials';
  static const kicker = 'Members Only · Vol. 01';
  static const when = 'Friday, January 15 · 8:00 PM–Midnight';
  static const whereLine1 = 'II, the second floor at Sexy Steak';
  static const whereLine2 = '1942 Grand River Ave, Detroit, MI 48226';
  static const dress = 'Cocktail attire · all black encouraged';
  static const closes = 'Friday, January 8 at 5:00 PM';
  static const spotsLeft = 24;
  static const image = 'assets/pcd/event_socials.jpg';
  static final DateTime start = DateTime(2027, 1, 15, 20);
}

/// A story in The Prime Edit.
class EditStory {
  const new({
    required this.category,
    required this.kicker,
    required this.headline,
    required this.headlineItalic,
    required this.body,
    required this.image,
    required this.alt,
    this.cta,
    this.link,
    this.action,
  });

  final String category;
  final String kicker;
  final String headline;
  final String headlineItalic;
  final String body;
  final String image;
  final String alt;
  final String? cta;

  /// External site.
  final String? link;

  /// In-app destination: 'rsvp', 'reserve', 'events', 'apply'.
  final String? action;
}

const String editIssue = 'December 2026';

const List<String> editCategories = [
  'All',
  'Specials',
  'Openings',
  'Events',
  'Giving',
  'People',
  'Careers',
];

const List<EditStory> editStories = [
  EditStory(
    category: 'Openings',
    kicker: 'Opening December',
    headline: 'Everybody knows',
    headlineItalic: 'your name.',
    body:
        'Stoli’s West Bloomfield, our neighborhood tavern named for our own '
        'Stoli, opens this December at 6203 Orchard Lake Rd. The Double '
        'Smashed Burger, pool, darts, trivia Tuesdays and a 13th Hour '
        'late-night menu.',
    image: 'assets/pcd/venue_stolis.jpg',
    alt: 'Stoli’s West Bloomfield',
    cta: 'eatatstolis.com',
    link: 'https://eatatstolis.com/',
  ),
  EditStory(
    category: 'Openings',
    kicker: 'The Latest Concept',
    headline: 'The Boat House',
    headlineItalic: 'on Walled Lake.',
    body:
        'Prime Concepts Detroit has acquired The Beach Tiki Bar & Boil on the '
        'shores of Walled Lake. The Beach stays open as it is until '
        'renovation begins in spring 2027, then reopens as The Boat House, a '
        'kitchen, bar & café.',
    image: 'assets/pcd/edit_boathouse.jpg',
    alt: 'Sunset over Walled Lake with The Boat House logo',
  ),
  EditStory(
    category: 'Openings',
    kicker: 'Opening this winter',
    headline: 'Aurora Italiana',
    headlineItalic: 'comes to Detroit.',
    body:
        'Our third Aurora address is coming to downtown Detroit this winter, '
        'joining West Bloomfield and Commerce.',
    image: 'assets/pcd/edit_aurora_detroit.jpg',
    alt: 'Rendering of the Aurora Italiana Detroit dining room and bar',
  ),
  EditStory(
    category: 'Events',
    kicker: 'Members only · Fri, Jan 15',
    headline: 'The Cut.',
    headlineItalic: 'Socials · Vol. 01',
    body:
        'Our first members-only night, on the second floor at Sexy Steak. '
        '8 PM to midnight. Cocktail attire, all black encouraged.',
    image: 'assets/pcd/event_socials.jpg',
    alt: 'Members dancing at The Cut. Socials',
    cta: 'RSVP',
    action: 'rsvp',
  ),
  EditStory(
    category: 'Events',
    kicker: 'Every Friday',
    headline: 'Nara Nights.',
    headlineItalic: 'Stays at Nara.',
    body:
        'What happens at Nara stays at Nara. Fridays get louder in the sushi '
        'lounge, open until midnight.',
    image: 'assets/pcd/edit_nara_nights.jpg',
    alt: 'Sparklers and guests on Nara Nights',
    cta: 'Reserve',
    action: 'reserve',
  ),
  EditStory(
    category: 'Events',
    kicker: 'Thursdays',
    headline: 'Ladies Night',
    headlineItalic: 'at Aurora.',
    body:
        'Every Thursday at Aurora Italiana West Bloomfield, with a different '
        'local host each week.',
    image: 'assets/pcd/edit_ladies.jpg',
    alt: 'Friends sharing champagne and cocktails at a booth',
    cta: 'Reserve',
    action: 'reserve',
  ),
  EditStory(
    category: 'Events',
    kicker: 'Thu, Feb 11 · 7 PM',
    headline: 'Prime29',
    headlineItalic: 'Wine Series.',
    body: 'An evening of wine and USDA Prime at Prime29 Steakhouse.',
    image: 'assets/pcd/edit_wine.jpg',
    alt: 'Red wine poured into a row of glasses',
    cta: 'See events',
    action: 'events',
  ),
  EditStory(
    category: 'Giving',
    kicker: 'Every PCD restaurant',
    headline: 'Give back',
    headlineItalic: 'while you dine.',
    body:
        'A portion of select dishes across our restaurants supports local '
        'kids through the Joe & Nora Barbat Family Foundation. Every meal is '
        'an opportunity to give.',
    image: 'assets/pcd/edit_giving.jpg',
    alt: 'The Giving Dish: one dish per restaurant, 10% gives back',
  ),
  EditStory(
    category: 'People',
    kicker: '500+ strong',
    headline: 'People over',
    headlineItalic: 'product.',
    body:
        'Prime Concepts Detroit proudly employs more than 500 people behind '
        'every plate, every pour and every service.',
    image: 'assets/pcd/edit_people.jpg',
    alt: 'An Aurora Italiana chef smiling on the line',
    cta: 'Join the 500+',
    action: 'apply',
  ),
];

/// "Weekly Specials" in The Edit.
class Special {
  const new({
    required this.spot,
    required this.name,
    required this.description,
    required this.image,
  });

  final String spot;
  final String name;
  final String description;
  final String image;
}

const List<Special> specials = [
  Special(
    spot: 'Aurora Italiana · West Bloomfield',
    name: 'Pan Seared Halibut',
    description:
        'Pan-seared halibut accompanied with sweet corn, fresh spinach, '
        'cherry tomatoes and a creamy saffron sauce.',
    image: 'assets/pcd/special_halibut.jpg',
  ),
  Special(
    spot: 'Aurora Italiana · West Bloomfield',
    name: 'Costolette d’Agnello con Risotto',
    description:
        'Char-broiled Colorado lamb chops paired with a velvety red '
        'wine-braised lamb ragù risotto, finished with butter, Parmesan '
        'cheese and lamb mint jus.',
    image: 'assets/pcd/special_lamb.jpg',
  ),
  Special(
    spot: 'Sexy Steak · Detroit',
    name: 'Lobster Fra Diavolo',
    description:
        '5 oz split South African lobster tail, lobster chunks simmered in '
        'our spicy tomato pan sauce tossed with spaghetti.',
    image: 'assets/pcd/special_lobster.jpg',
  ),
  Special(
    spot: 'Sexy Steak · Detroit',
    name: 'Crab Grilled Oysters',
    description:
        'Fresh oysters topped with lump crab, seasoned bread crumbs, garlic '
        'butter and grilled to perfection.',
    image: 'assets/pcd/special_oysters.jpg',
  ),
];

/// Careers form options.
const List<String> careerRoles = [
  'Server',
  'Bartender',
  'Host',
  'Line Cook',
  'Sushi Chef',
  'Management',
  'Other',
];

const List<String> careerSpots = [
  'Prime29',
  'Sexy Steak',
  'Aurora Italiana',
  'Nara',
  'Stoli’s',
  'Wabeek Club',
  'Castle Hall',
  'Any',
];

/// A private-events venue card.
class EventSpace {
  const new({
    required this.name,
    required this.kicker,
    required this.body,
    required this.capacities,
    required this.image,
    required this.email,
    required this.phone,
  });

  final String name;
  final String kicker;
  final String body;
  final List<String> capacities;
  final String image;
  final String email;
  final String phone;
}

const List<EventSpace> eventSpaces = [
  EventSpace(
    name: 'Castle Hall',
    kicker: 'Planning something bigger?',
    body:
        'The 3rd & 4th floors of the historic 1900 GAR Building, overlooking '
        'Beacon Park, with Sexy Steak’s kitchen directly below.',
    capacities: [
      'Grand Ballroom up to 180 seated, 250 strolling',
      'Cass Hall & Adams Lounge up to 120 combined',
    ],
    image: 'assets/pcd/pe_castle_hall.jpg',
    email: 'events@primeconceptsdetroit.com',
    phone: '(313) 403-1000',
  ),
  EventSpace(
    name: 'Wabeek Club',
    kicker: 'The Art of Hosting',
    body:
        'One ballroom overlooking Haines Lake and rolling greens, divisible '
        'for smaller groups. Corporate events & private celebrations, from '
        'vision to execution.',
    capacities: ['Up to 400 guests'],
    image: 'assets/pcd/pe_wabeek.jpg',
    email: 'events@primeconceptsdetroit.com',
    phone: '(248) 737-7463',
  ),
  EventSpace(
    name: 'Aurora Italiana · West Bloomfield',
    kicker: 'Coastal Italian',
    body: 'The Capri Room, with a dance floor, a private bar and full A/V.',
    capacities: [
      'Intimate dinners to full buyouts of up to 350',
      '10,000 sq ft',
    ],
    image: 'assets/pcd/pe_capri.jpg',
    email: 'events@primeconceptsdetroit.com',
    phone: '(248) 782-3000',
  ),
  EventSpace(
    name: 'Aurora Italiana · Commerce',
    kicker: 'Lakeside Italian',
    body:
        'Waterfront Italian on Union Lake, with two combinable upstairs rooms, '
        'balcony access and a private bar.',
    capacities: ['Up to 200 guests across two levels'],
    image: 'assets/pcd/pe_lakeside.jpg',
    email: 'events@primeconceptsdetroit.com',
    phone: '(248) 360-6650',
  ),
  EventSpace(
    name: 'Sexy Steak',
    kicker: 'Detroit, you’re so sexy',
    body:
        'Downtown’s premier steakhouse inside the castle-like GAR Building, '
        'with prime & halal-certified beef, an oyster bar and fresh pasta.',
    capacities: ['Main dining room up to 120', 'Second floor up to 100'],
    image: 'assets/pcd/pe_sexy.jpg',
    email: 'events@primeconceptsdetroit.com',
    phone: '(313) 403-1000',
  ),
  EventSpace(
    name: 'Prime29 Steakhouse',
    kicker: 'Classic. Dependable. Refined.',
    body:
        'Dry-aged prime cuts and award-winning service, from intimate seated '
        'dinners to daytime corporate functions.',
    capacities: ['Three private spaces', 'Up to 70 guests'],
    image: 'assets/pcd/pe_prime29.jpg',
    email: 'events@primeconceptsdetroit.com',
    phone: '(248) 737-7463',
  ),
  EventSpace(
    name: 'Nara Sushi & Hibachi',
    kicker: 'Fire up the night',
    body:
        'Interactive hibachi tables, a sushi lounge with DJ booth & full A/V, '
        'and covered & outdoor patios. Energy built into the room.',
    capacities: ['Sushi Lounge up to 100', 'Lounge & Patio combinable'],
    image: 'assets/pcd/pe_nara.jpg',
    email: 'events@primeconceptsdetroit.com',
    phone: '(248) 847-0000',
  ),
];

const List<String> occasionTypes = [
  'Birthday',
  'Corporate',
  'Wedding',
  'Rehearsal Dinner',
  'Holiday Party',
  'Other',
];

const List<String> timesOfDay = ['Daytime', 'Evening', 'Late Night'];

const List<String> reachBy = ['Phone', 'Email', 'Text'];

/// Rating moods in the after-dinner prompt.
enum DiningMood {
  needsWork('Needs work', 'assets/pcd/review_needs_work.jpg', 2),
  good('Good service', 'assets/pcd/review_good.jpg', 4),
  prime('Prime service', 'assets/pcd/review_prime.jpg', 5);

  new(this.label, this.image, this.stars);

  final String label;
  final String image;

  /// Stored rating (1–5) when the prompt is for an order.
  final int stars;
}

/// Gift card amounts in dollars.
const List<int> giftAmounts = [50, 100, 250, 500];

/// Table booking choices.
const List<String> partySizes = ['1', '2', '3', '4', '5', '6', '7', '8+'];
const List<String> seatingOptions = ['Booth', 'Table', 'Bar', 'Patio'];
const List<String> occasions = [
  'None',
  'Birthday',
  'Anniversary',
  'Date Night',
  'Business',
];
const List<String> dietaryOptions = [
  'Vegetarian',
  'Vegan',
  'Gluten-free',
  'Dairy-free',
  'Nut allergy',
  'Shellfish allergy',
  'Halal',
  'Keto',
];
