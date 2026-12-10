import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/prime29_ui.dart';
import 'package:widgetbook/widgetbook.dart';

WidgetbookUseCase _uc(String name, Widget Function(BuildContext) builder) =>
    WidgetbookUseCase(name: name, builder: builder);

WidgetbookComponent _c(String name, List<WidgetbookUseCase> useCases) =>
    WidgetbookComponent(name: name, useCases: useCases);

void _noop() {}

const _trackerSteps = [
  TrackerStep(label: 'Placed', icon: Prime29Icons.orders),
  TrackerStep(label: 'Accepted', icon: Prime29Icons.check),
  TrackerStep(label: 'Preparing', icon: Prime29Icons.cooking),
  TrackerStep(label: 'On its way', icon: Prime29Icons.delivery),
  TrackerStep(label: 'Delivered', icon: Prime29Icons.home),
];

/// Every component, grouped as in DESIGN.md §7.
final List<WidgetbookNode> directories = [
  WidgetbookFolder(
    name: 'Actions',
    children: [
      _c('PrimaryButton', [
        _uc(
          'Default',
          (context) => PrimaryButton(
            label: context.knobs.string(label: 'Label', initialValue: 'Add'),
            trailing: context.knobs.string(
              label: 'Trailing',
              initialValue: r'$18.49',
            ),
            loading: context.knobs.boolean(label: 'Loading'),
            onPressed: context.knobs.boolean(label: 'Disabled') ? null : _noop,
          ),
        ),
      ]),
      _c('Secondary / Quiet / Destructive', [
        _uc(
          'All',
          (context) => const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SecondaryButton(label: 'Enter an address', onPressed: _noop),
              SizedBox(height: 12),
              QuietButton(label: 'Edit', onPressed: _noop),
              SizedBox(height: 12),
              DestructiveButton(label: 'Cancel order', onPressed: _noop),
              SizedBox(height: 12),
              Prime29IconButton(
                icon: Prime29Icons.share,
                semanticLabel: 'Share',
                onPressed: _noop,
              ),
            ],
          ),
        ),
      ]),
    ],
  ),
  WidgetbookFolder(
    name: 'Inputs',
    children: [
      _c('Text fields', [
        _uc(
          'All',
          (context) => Column(
            children: [
              Prime29TextField(
                label: 'Email',
                error: context.knobs.boolean(label: 'Error')
                    ? 'Enter a valid email, like name@example.com.'
                    : null,
              ),
              const SizedBox(height: 12),
              PhoneField(controller: TextEditingController()),
              const SizedBox(height: 12),
              const SearchField(hint: 'Search restaurants or dishes'),
              const SizedBox(height: 12),
              OtpField(onCompleted: (_) {}),
            ],
          ),
        ),
      ]),
      _c('SegmentedSwitch', [
        _uc('Delivery / Pickup', (context) => const _SegmentDemo()),
      ]),
      _c('QuantityStepper', [
        _uc('Default', (context) => const _StepperDemo()),
      ]),
      _c('Option rows', [
        _uc(
          'Radio & check',
          (context) => const Column(
            children: [
              RadioRow(label: 'Medium 12"', selected: true, onTap: _noop),
              RadioRow(
                label: 'Large 14"',
                trailing: r'+$3.00',
                selected: false,
                onTap: _noop,
              ),
              CheckRow(
                label: 'Mushrooms',
                trailing: r'+$1.50',
                selected: true,
                onTap: _noop,
              ),
              CheckRow(
                label: 'Olives',
                subtitle: 'Sold out',
                selected: false,
                enabled: false,
                onTap: _noop,
              ),
            ],
          ),
        ),
        _uc(
          'Placement',
          (context) =>
              PlacementPicker(value: Placement.whole, onChanged: (_) {}),
        ),
      ]),
      _c('TipSelector', [
        _uc(
          'Default',
          (context) => TipSelector(
            selectedIndex: 1,
            onSelected: (_) {},
            options: const [
              TipOption(label: '15%', amountLabel: r'$3.30', percentBps: 1500),
              TipOption(label: '18%', amountLabel: r'$3.96', percentBps: 1800),
              TipOption(label: '20%', amountLabel: r'$4.40', percentBps: 2000),
              TipOption(label: 'Custom', amountLabel: 'Other'),
            ],
          ),
        ),
      ]),
    ],
  ),
  WidgetbookFolder(
    name: 'Customer display',
    children: [
      _c('RestaurantCard', [
        _uc(
          'Open',
          (context) => const RestaurantCard(
            name: "Tony's Pizza",
            meta: r'Pizza · 25–35 min · $1.99 delivery · 1.2 mi',
            rating: '4.7',
            offer: r'$5 off $25',
            onTap: _noop,
          ),
        ),
        _uc(
          'Closed',
          (context) => const RestaurantCard(
            name: 'Casa Verde',
            meta: 'Mexican · 2.4 mi',
            closedLabel: 'Opens 11:00 AM',
            onTap: _noop,
          ),
        ),
      ]),
      _c('MenuItemTile', [
        _uc(
          'Default',
          (context) => MenuItemTile(
            name: 'Pepperoni Pizza',
            description: 'Hand-tossed crust, tomato sauce, mozzarella.',
            price: r'from $12.99',
            calories: '720–1,050 cal',
            badges: const ['Popular'],
            soldOut: context.knobs.boolean(label: 'Sold out'),
            onTap: _noop,
            onQuickAdd: _noop,
          ),
        ),
      ]),
      _c('CartLineTile', [
        _uc(
          'Default',
          (context) => const CartLineTile(
            id: '1',
            name: 'Pepperoni Pizza',
            quantity: 2,
            price: r'$29.98',
            modifiers: 'Large · Thin crust',
            onTap: _noop,
            onRemove: _noop,
          ),
        ),
      ]),
      _c('PriceBreakdown', [
        _uc(
          'Checkout',
          (context) => const PriceBreakdown(
            lines: [
              PriceLine(label: 'Subtotal', amount: r'$29.98'),
              PriceLine(
                label: 'Discount',
                amount: r'−$5.00',
                tone: Tone.success,
              ),
              PriceLine(
                label: 'Service fee',
                amount: r'$1.50',
                info: 'Helps run the platform.',
              ),
              PriceLine(label: 'Estimated tax', amount: r'$2.21'),
              PriceLine(label: 'Total', amount: r'$28.69', emphasis: true),
            ],
          ),
        ),
      ]),
      _c('OrderStatusTracker', [
        _uc(
          'Live',
          (context) => OrderStatusTracker(
            steps: _trackerSteps,
            currentIndex: context.knobs.int.slider(
              label: 'Step',
              initialValue: 2,
              max: 4,
            ),
          ),
        ),
      ]),
      _c('OrderCard', [
        _uc(
          'Delivered',
          (context) => const OrderCard(
            restaurantName: "Tony's Pizza",
            summary: '2 items · Fri, Dec 12',
            status: 'Delivered',
            statusTone: Tone.success,
            total: r'$32.18',
            onTap: _noop,
            onReorder: _noop,
          ),
        ),
      ]),
      _c('Feedback', [
        _uc(
          'Banners & tags',
          (context) => const Column(
            children: [
              InfoBanner(message: 'Prices may differ from in-store.'),
              SizedBox(height: 12),
              InfoBanner(
                tone: Tone.error,
                title: "We couldn't reach the restaurant",
                message: 'Check your connection and try again.',
              ),
              SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  Prime29Tag(label: 'Popular', tone: Tone.accent),
                  Prime29Tag(label: 'Vegan', tone: Tone.success),
                  Prime29Badge(count: 3),
                ],
              ),
            ],
          ),
        ),
        _uc(
          'Empty state',
          (context) => const EmptyState(
            icon: Prime29Icons.bag,
            title: 'Your bag is empty',
            message: 'Add something tasty to get started.',
            actionLabel: 'Browse restaurants',
            onAction: _noop,
          ),
        ),
        _uc(
          'Skeleton',
          (context) => const Column(
            children: [
              Skeleton(height: 160),
              SizedBox(height: 12),
              Skeleton(height: 20, width: 200),
            ],
          ),
        ),
      ]),
      _c('FloatingCartBar', [
        _uc(
          'Default',
          (context) => FloatingCartBar(
            itemCount: context.knobs.int.slider(
              label: 'Items',
              initialValue: 2,
              min: 1,
              max: 9,
            ),
            totalCents: 2740,
            formatTotal: (c) =>
                '\$${c ~/ 100}.${(c % 100).toString().padLeft(2, '0')}',
            onTap: _noop,
          ),
        ),
      ]),
    ],
  ),
  WidgetbookFolder(
    name: 'Loyalty',
    children: [
      _c('LoyaltyCard', [
        _uc(
          'Default',
          (context) => LoyaltyCard(
            restaurantName: "Tony's Pizza",
            points: context.knobs.int.slider(
              label: 'Points',
              initialValue: 1240,
              max: 5000,
            ),
            tierName: 'Member',
            nextRewardLabel: '360 pts to a free pizza',
            progress: 0.64,
            brandColor: const Color(0xFFB8432F),
          ),
        ),
      ]),
      _c('RewardTile', [
        _uc(
          'Unlocked & locked',
          (context) => const Row(
            children: [
              Expanded(
                child: RewardTile(
                  name: 'Free 2-liter',
                  pointsCost: 250,
                  onTap: _noop,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: RewardTile(
                  name: 'Free medium pizza',
                  pointsCost: 1000,
                  pointsNeeded: 360,
                  onTap: _noop,
                ),
              ),
            ],
          ),
        ),
      ]),
    ],
  ),
  WidgetbookFolder(
    name: 'Merchant',
    children: [
      _c('OrderTicketCard', [
        _uc(
          'New',
          (context) => const OrderTicketCard(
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
            posBadge: PosSyncBadge(ok: true),
            onTap: _noop,
          ),
        ),
        _uc(
          'Late',
          (context) => const OrderTicketCard(
            code: '#B3QX',
            customerName: 'Robert',
            modeLabel: 'Delivery',
            modeIcon: Prime29Icons.delivery,
            itemCount: 1,
            total: r'$18.49',
            dueLabel: 'Late 4 min',
            late: true,
            posBadge: PosSyncBadge(ok: false),
            onTap: _noop,
          ),
        ),
      ]),
      _c('PrepTimePicker', [
        _uc(
          'Default',
          (context) => PrepTimePicker(value: 20, onChanged: (_) {}),
        ),
      ]),
      _c('MetricTile', [
        _uc(
          'Default',
          (context) => const MetricTile(
            label: 'Sales today',
            value: r'$2,418',
            delta: '+12% vs last Thursday',
            deltaPositive: true,
          ),
        ),
      ]),
      _c('NewOrderAlertOverlay', [
        _uc(
          'Default',
          (context) => const NewOrderAlertOverlay(
            message: r'New order #A7K2 · Pickup · $32.18',
            onView: _noop,
          ),
        ),
      ]),
    ],
  ),
];

class _SegmentDemo extends StatefulWidget {
  const new();

  @override
  State<_SegmentDemo> createState() => _SegmentDemoState();
}

class _SegmentDemoState extends State<_SegmentDemo> {
  var _mode = 'delivery';

  @override
  Widget build(BuildContext context) => SegmentedSwitch<String>(
    value: _mode,
    onChanged: (v) => setState(() => _mode = v),
    options: const [
      SegmentOption(
        value: 'delivery',
        label: 'Delivery',
        icon: Prime29Icons.delivery,
      ),
      SegmentOption(value: 'pickup', label: 'Pickup', icon: Prime29Icons.store),
    ],
  );
}

class _StepperDemo extends StatefulWidget {
  const new();

  @override
  State<_StepperDemo> createState() => _StepperDemoState();
}

class _StepperDemoState extends State<_StepperDemo> {
  var _value = 1;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: QuantityStepper(
      value: _value,
      onChanged: (v) => setState(() => _value = v),
    ),
  );
}
