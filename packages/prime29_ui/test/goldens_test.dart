import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/prime29_ui.dart';

import 'helpers/golden.dart';

void main() {
  prime29GoldenTest(
    'buttons',
    fileName: 'buttons',
    scenarios: {
      'primary': () => PrimaryButton(
        label: 'Add to cart',
        trailing: r'$18.49',
        onPressed: () {},
      ),
      'primary loading': () =>
          PrimaryButton(label: 'Place order', loading: true, onPressed: () {}),
      'primary disabled': () =>
          const PrimaryButton(label: 'Choose a size', onPressed: null),
      'secondary': () =>
          SecondaryButton(label: 'Enter an address', onPressed: () {}),
      'quiet': () => QuietButton(label: 'Edit', onPressed: () {}),
      'destructive': () =>
          DestructiveButton(label: 'Cancel order', onPressed: () {}),
      'icon': () => Prime29IconButton(
        icon: Prime29Icons.share,
        semanticLabel: 'Share',
        onPressed: () {},
      ),
    },
  );

  prime29GoldenTest(
    'inputs',
    fileName: 'inputs',
    scenarios: {
      'text field': () => const Prime29TextField(
        label: 'Apt, suite or floor',
        helper: 'Optional',
      ),
      'text field error': () => const Prime29TextField(
        label: 'Email',
        error: 'Enter a valid email, like name@example.com.',
      ),
      'phone': () => PhoneField(controller: TextEditingController()),
      'search': () => const SearchField(hint: 'Search restaurants or dishes'),
      'segmented': () => SegmentedSwitch<String>(
        value: 'delivery',
        onChanged: (_) {},
        options: const [
          SegmentOption(
            value: 'delivery',
            label: 'Delivery',
            icon: Prime29Icons.delivery,
          ),
          SegmentOption(
            value: 'pickup',
            label: 'Pickup',
            icon: Prime29Icons.store,
          ),
        ],
      ),
      'chips': () => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          Prime29Chip(
            label: 'Pizza',
            icon: Prime29Icons.pizza,
            selected: true,
            onSelected: (_) {},
          ),
          Prime29Chip(label: 'Open now', selected: false, onSelected: (_) {}),
        ],
      ),
      'stepper': () => QuantityStepper(value: 2, onChanged: (_) {}),
    },
  );

  prime29GoldenTest(
    'selection',
    fileName: 'selection',
    scenarios: {
      'radio rows': () => Column(
        children: [
          RadioRow(label: 'Medium 12"', selected: true, onTap: () {}),
          RadioRow(
            label: 'Large 14"',
            trailing: r'+$3.00',
            selected: false,
            onTap: () {},
          ),
        ],
      ),
      'check rows': () => Column(
        children: [
          CheckRow(
            label: 'Mushrooms',
            trailing: r'+$1.50',
            selected: true,
            onTap: () {},
          ),
          CheckRow(
            label: 'Olives',
            trailing: r'+$1.50',
            selected: false,
            enabled: false,
            subtitle: 'Sold out',
            onTap: () {},
          ),
        ],
      ),
      'placement': () =>
          PlacementPicker(value: Placement.left, onChanged: (_) {}),
      'tips': () => TipSelector(
        selectedIndex: 1,
        onSelected: (_) {},
        options: const [
          TipOption(label: '15%', amountLabel: r'$3.30', percentBps: 1500),
          TipOption(label: '18%', amountLabel: r'$3.96', percentBps: 1800),
          TipOption(label: '20%', amountLabel: r'$4.40', percentBps: 2000),
          TipOption(label: 'Custom', amountLabel: 'Other'),
          TipOption(label: 'None', amountLabel: r'$0', percentBps: 0),
        ],
      ),
      'toggle': () => ToggleRow(
        label: 'Order updates by text',
        help: 'Message and data rates may apply.',
        value: true,
        onChanged: (_) {},
      ),
    },
  );

  prime29GoldenTest(
    'display',
    fileName: 'display',
    scenarios: {
      'restaurant card': () => RestaurantCard(
        name: "Tony's Pizza",
        meta: r'Pizza · 25–35 min · $1.99 delivery · 1.2 mi',
        rating: '4.7',
        offer: r'$5 off $25',
        onTap: () {},
      ),
      'restaurant closed': () => RestaurantCard(
        name: 'Casa Verde',
        meta: 'Mexican · 2.4 mi',
        closedLabel: 'Opens 11:00 AM',
        onTap: () {},
      ),
      'menu item': () => MenuItemTile(
        name: 'Pepperoni Pizza',
        description: 'Hand-tossed crust, tomato sauce, mozzarella, pepperoni.',
        price: r'from $12.99',
        calories: '720–1,050 cal',
        badges: const ['Popular', 'Spicy'],
        onTap: () {},
        onQuickAdd: () {},
      ),
      'menu item sold out': () => MenuItemTile(
        name: 'Garlic Knots',
        price: r'$5.49',
        soldOut: true,
        onTap: () {},
      ),
      'cart line': () => CartLineTile(
        id: '1',
        name: 'Pepperoni Pizza',
        quantity: 2,
        price: r'$29.98',
        modifiers: 'Large · Thin crust · Left half: Mushrooms',
        onTap: () {},
        onRemove: () {},
      ),
      'price breakdown': () => const PriceBreakdown(
        lines: [
          PriceLine(label: 'Subtotal', amount: r'$29.98'),
          PriceLine(label: 'Discount', amount: r'−$5.00', tone: Tone.success),
          PriceLine(
            label: 'Service fee',
            amount: r'$1.50',
            info: 'Helps run the platform.',
          ),
          PriceLine(label: 'Estimated tax', amount: r'$2.21'),
          PriceLine(label: 'Total', amount: r'$28.69', emphasis: true),
        ],
      ),
      'tracker': () => const OrderStatusTracker(
        currentIndex: 2,
        steps: [
          TrackerStep(label: 'Placed', icon: Prime29Icons.orders),
          TrackerStep(label: 'Accepted', icon: Prime29Icons.check),
          TrackerStep(label: 'Preparing', icon: Prime29Icons.cooking),
          TrackerStep(label: 'On its way', icon: Prime29Icons.delivery),
          TrackerStep(label: 'Delivered', icon: Prime29Icons.home),
        ],
      ),
      'order card': () => OrderCard(
        restaurantName: "Tony's Pizza",
        summary: '2 items · Fri, Dec 12',
        status: 'Delivered',
        statusTone: Tone.success,
        total: r'$32.18',
        onTap: () {},
        onReorder: () {},
      ),
      'banners': () => const Column(
        children: [
          InfoBanner(message: 'Prices may differ from in-store.'),
          SizedBox(height: 8),
          InfoBanner(
            tone: Tone.error,
            title: "We couldn't reach the restaurant",
            message: 'Check your connection and try again.',
          ),
        ],
      ),
      'tags & rating': () => const Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Prime29Tag(label: 'Popular', tone: Tone.accent),
          Prime29Tag(label: 'Vegan', tone: Tone.success),
          Prime29Badge(count: 3),
          RatingStars(rating: 4),
        ],
      ),
      'empty state': () => EmptyState(
        icon: Prime29Icons.bag,
        title: 'Your bag is empty',
        message: 'Add something tasty to get started.',
        actionLabel: 'Browse restaurants',
        onAction: () {},
      ),
    },
  );

  prime29GoldenTest(
    'loyalty',
    fileName: 'loyalty',
    width: 380,
    scenarios: {
      'loyalty card': () => const LoyaltyCard(
        restaurantName: "Tony's Pizza",
        points: 1240,
        tierName: 'Member',
        nextRewardLabel: '360 pts to a free pizza',
        progress: 0.64,
        brandColor: Color(0xFFB8432F),
      ),
      'reward tiles': () => Row(
        children: [
          Expanded(
            child: RewardTile(
              name: 'Free 2-liter',
              pointsCost: 250,
              onTap: () {},
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: RewardTile(
              name: 'Free medium pizza',
              pointsCost: 1000,
              pointsNeeded: 360,
              onTap: () {},
            ),
          ),
        ],
      ),
      'rewards strip': () =>
          const RewardsStrip(message: 'You have 640 pts · 360 to a free pizza'),
    },
  );

  prime29GoldenTest(
    'merchant',
    fileName: 'merchant',
    width: 420,
    scenarios: {
      'ticket new': () => OrderTicketCard(
        code: '#A7K2',
        customerName: 'Maya',
        modeLabel: 'Pickup',
        modeIcon: Prime29Icons.store,
        itemCount: 3,
        total: r'$32.18',
        dueLabel: 'Due 7:42 PM · 12 min',
        unacknowledged: true,
        hasNotes: true,
        hasAllergy: true,
        isMember: true,
        posBadge: const PosSyncBadge(ok: true),
        items: const [(2, 'Smash Burger'), (1, 'Crispy Fries')],
        ageLabel: '3 min',
        actionLabel: 'Accept',
        onAction: () {},
        onTap: () {},
      ),
      'ticket late': () => OrderTicketCard(
        code: '#B3QX',
        customerName: 'Robert',
        modeLabel: 'Delivery',
        modeIcon: Prime29Icons.delivery,
        itemCount: 1,
        total: r'$18.49',
        dueLabel: 'Late 4 min',
        late: true,
        posBadge: const PosSyncBadge(ok: false),
        items: const [(1, 'Chocolate Shake')],
        ageLabel: '14 min',
        ageAlert: true,
        actionLabel: 'Handed over',
        actionSuccess: true,
        onAction: () {},
        onTap: () {},
      ),
      'prep picker': () => PrepTimePicker(value: 20, onChanged: (_) {}),
      'metric': () => const MetricTile(
        label: 'Sales today',
        value: r'$2,418',
        delta: '+12% vs last Thursday',
        deltaPositive: true,
      ),
      'alert': () => NewOrderAlertOverlay(
        message: r'New order #A7K2 · Pickup · $32.18',
        onView: () {},
      ),
    },
  );

  prime29GoldenTest(
    'charts',
    fileName: 'charts',
    scenarios: {
      'columns': () => const ChartCard(
        title: 'Sales by hour',
        subtitle: 'Busiest 6 PM',
        child: ColumnChart(
          values: [0, 0, 2, 5, 9, 4, 3, 7, 12, 8, 2, 0],
          labels: ['11 AM', '', '', '', '', '', '5 PM', '', '', '', '', ''],
          semanticLabel: 'Sales by hour, busiest at 6 PM',
        ),
      ),
      'ranked': () => const ChartCard(
        title: 'Top items',
        child: RankedBars(
          entries: [
            ('Pepperoni', 4500, r'$45.00'),
            ('Garlic knots', 1800, r'$18.00'),
            ('Soda', 600, r'$6.00'),
          ],
        ),
      ),
      'split': () => const ChartCard(
        title: 'Delivery vs pickup',
        child: SplitBar(
          segments: [('Delivery', 6), ('Pickup', 3), ('Curbside', 1)],
        ),
      ),
      'spark': () => const ChartCard(
        title: 'Loyalty share',
        trailing: Text('42%'),
        child: Sparkline(
          values: [0.3, 0.35, 0.32, 0.4, 0.42, 0.38, 0.45],
          semanticLabel: 'Loyalty share rising to 45%',
        ),
      ),
      'empty': () => const ChartCard(
        title: 'Delivery vs pickup',
        child: SplitBar(segments: [('Delivery', 0), ('Pickup', 0)]),
      ),
    },
  );

  prime29GoldenTest(
    'pcd',
    fileName: 'pcd',
    scenarios: {
      'title': () => SizedBox(
        width: 360,
        child: PcdTitle(
          'Order',
          subtitle: 'Pick up, get it delivered, or send a gift card.',
          trailing: ConciergeButton(onPressed: () {}),
        ),
      ),
      'sub-page title': () => SizedBox(
        width: 360,
        child: PcdTitle(
          'Checkout',
          subtitle: 'Delivery from Nara Sushi & Hibachi',
          onBack: () {},
        ),
      ),
      'kicker': () => const Kicker('Popular items'),
      'pills': () => SizedBox(
        width: 360,
        child: PillChoices<String>(
          options: const ['All', 'Steak', 'Italian', 'Sushi', 'Bar'],
          selected: const {'All'},
          onSelected: (_) {},
          labelOf: (s) => s,
        ),
      ),
      'card + details': () => const SizedBox(
        width: 360,
        child: PcdCard(
          child: Column(
            children: [
              DetailRow('Subtotal', r'$43.00'),
              DetailRow('Tax', r'$2.32'),
              DetailRow('Total', r'$56.94', strong: true),
            ],
          ),
        ),
      ),
      'stripe panel': () => const SizedBox(
        width: 360,
        child: StripePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Kicker('Arriving'),
              Text('7:40 PM'),
              SizedBox(height: 8),
              RedProgress(value: 0.72),
            ],
          ),
        ),
      ),
      'points gauge': () =>
          const PointsGauge(value: 0.68, child: Center(child: Text('1,700'))),
      'switch': () => SizedBox(
        width: 360,
        child: PcdSwitch(
          value: true,
          onChanged: (_) {},
          label: 'Table card for this visit',
          subtitle: 'Reserved for The Cut',
        ),
      ),
      'timeline': () => const SizedBox(
        width: 360,
        child: Column(
          children: [
            TimelineStep(
              title: 'Order placed',
              detail: '7:02 PM',
              state: StepState.complete,
            ),
            TimelineStep(
              title: 'Picked up by your driver',
              detail: '7:24 PM',
              state: StepState.editing,
            ),
            TimelineStep(
              title: 'Delivered',
              detail: 'Estimated 7:40 PM',
              state: StepState.indexed,
            ),
          ],
        ),
      ),
      'tags + avatar': () => const SizedBox(
        width: 300,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StatusTag('Confirmed'),
            StatusTag('Dined', filled: false),
            InitialsAvatar('Rachel Malvich', size: 56),
            SuccessMark(),
          ],
        ),
      ),
      'member code': () => ColoredBox(
        color: Prime29Colors.dark.tomato,
        child: const Padding(
          padding: EdgeInsets.all(12),
          child: MemberCode(data: 'pcd:member:demo', size: 120),
        ),
      ),
      'nav bar': () => SizedBox(
        width: 390,
        child: PcdNavBar(
          index: 0,
          onSelect: (_) {},
          items: const [
            PcdNavItem(label: 'Home', icon: Prime29Icons.home),
            PcdNavItem(label: 'Reserve', icon: Prime29Icons.calendar),
            PcdNavItem(label: 'Order', icon: Prime29Icons.bag, badge: 2),
            PcdNavItem(label: 'The Edit', icon: Prime29Icons.note),
            PcdNavItem(label: 'The Cut', cutTile: true),
          ],
        ),
      ),
    },
  );
}
