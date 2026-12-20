import 'package:cafeq/core/theme/app_theme.dart';
import 'package:cafeq/core/widgets/app_button.dart';
import 'package:cafeq/features/kitchen/screens/kitchen_home_screen.dart';
import 'package:cafeq/features/student/widgets/notice_host.dart';
import 'package:cafeq/models/auth_session.dart';
import 'package:cafeq/providers/auth_provider.dart';
import 'package:cafeq/providers/notice_provider.dart';
import 'package:cafeq/providers/order_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cafeq/models/cafe_order.dart';
import 'package:cafeq/models/order_line.dart';
import 'package:cafeq/models/order_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

CafeOrder _boardOrder({
  required String id,
  required OrderStatus status,
  required DateTime createdAt,
  required int tokenNo,
  DateTime? pickupTime,
  String restaurantName = 'Spice Counter',
  String notes = '',
}) {
  return CafeOrder(
    id: id,
    userId: 'student-1',
    cafeteriaId: 'cafe-main',
    cafeteriaName: 'Main Mess',
    restaurantId: 'rest-spice',
    restaurantName: restaurantName,
    items: const [
      OrderLine(
        menuItemId: 'biryani',
        name: 'Biryani',
        unitPrice: 250,
        quantity: 1,
        isVeg: false,
      ),
    ],
    total: 250,
    status: status,
    tokenNo: tokenNo,
    counterId: 'counter-1',
    orderGroupId: 'group-1',
    createdAt: createdAt,
    notes: notes,
    pickupTime: pickupTime,
  );
}

CafeOrder _pendingOrder() {
  return CafeOrder(
    id: 'order-1',
    userId: 'student-1',
    cafeteriaId: 'cafe-main',
    cafeteriaName: 'Main Mess',
    restaurantId: 'rest-spice',
    restaurantName: 'Spice Counter',
    items: const [
      OrderLine(
        menuItemId: 'biryani',
        name: 'Biryani',
        unitPrice: 250,
        quantity: 1,
        isVeg: false,
      ),
    ],
    total: 250,
    status: OrderStatus.pending,
    tokenNo: 7,
    counterId: 'counter-1',
    orderGroupId: 'group-1',
    createdAt: DateTime(2026, 11, 21, 12),
    notes: 'Less spice',
  );
}

Future<void> _pumpBoard(
  WidgetTester tester, {
  required List<CafeOrder> orders,
  required Size size,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: KitchenLaneBoard(
          orders: orders,
          busy: const {},
          now: DateTime(2026, 11, 21, 12, 30),
          onAdvance: (_) async {},
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('AppButton shows its label and blocks taps while loading', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppButton(
            label: 'Place order',
            loading: true,
            onPressed: () => taps++,
          ),
        ),
      ),
    );

    expect(find.text('Place order'), findsNothing);
    await tester.tap(find.byType(AppButton));
    expect(taps, 0);
  });

  testWidgets('a pending order card lays out inside the kitchen lanes', (tester) async {
    await _pumpBoard(
      tester,
      orders: [_pendingOrder()],
      size: const Size(1200, 240),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('New (1)'), findsOneWidget);
    expect(find.text('Start preparing'), findsOneWidget);
    expect(find.text('007'), findsOneWidget);
    expect(find.text('Preparing (0)'), findsOneWidget);
    expect(find.text('Ready (0)'), findsOneWidget);
  });

  testWidgets('the orders page lays out with no orders and with several', (tester) async {
    await _pumpBoard(
      tester,
      orders: const [],
      size: const Size(1200, 720),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('New (0)'), findsOneWidget);
    expect(find.text('Preparing (0)'), findsOneWidget);
    expect(find.text('Ready (0)'), findsOneWidget);
    expect(find.text('In queue 0'), findsOneWidget);

    final now = DateTime(2026, 11, 21, 12, 30);
    await _pumpBoard(
      tester,
      orders: [
        _boardOrder(
          id: 'walk-in',
          status: OrderStatus.pending,
          createdAt: now.subtract(const Duration(minutes: 20)),
          tokenNo: 7,
          notes: 'Less spice',
        ),
        _boardOrder(
          id: 'due',
          status: OrderStatus.pending,
          createdAt: now.subtract(const Duration(hours: 2)),
          pickupTime: now.add(const Duration(minutes: 4)),
          tokenNo: 11,
          restaurantName: 'this restaurant',
        ),
        _boardOrder(
          id: 'cooking',
          status: OrderStatus.preparing,
          createdAt: now.subtract(const Duration(minutes: 8)),
          tokenNo: 4,
        ),
        _boardOrder(
          id: 'done',
          status: OrderStatus.ready,
          createdAt: now.subtract(const Duration(minutes: 30)),
          tokenNo: 2,
        ),
        _boardOrder(
          id: 'later',
          status: OrderStatus.pending,
          createdAt: now.subtract(const Duration(minutes: 5)),
          pickupTime: now.add(const Duration(hours: 2)),
          tokenNo: 15,
        ),
      ],
      size: const Size(1200, 720),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('New (2)'), findsOneWidget);
    expect(find.text('Preparing (1)'), findsOneWidget);
    expect(find.text('Ready (1)'), findsOneWidget);
    expect(find.text('In queue 4'), findsOneWidget);
    expect(find.textContaining('SCHEDULED'), findsOneWidget);
    expect(find.text('Main Mess'), findsWidgets);
    expect(find.text('this restaurant'), findsNothing);
    expect(find.text('Start preparing'), findsWidgets);
    expect(find.text('Mark ready'), findsOneWidget);
    expect(find.text('Mark collected'), findsOneWidget);

    await _pumpBoard(
      tester,
      orders: [
        _boardOrder(
          id: 'walk-in',
          status: OrderStatus.pending,
          createdAt: now.subtract(const Duration(minutes: 20)),
          tokenNo: 7,
        ),
      ],
      size: const Size(420, 700),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('New (1)'), findsOneWidget);
  });

  testWidgets('an empty kitchen lane lays out in a short window', (tester) async {
    await _pumpBoard(
      tester,
      orders: const [],
      size: const Size(1200, 240),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('All clear'), findsWidgets);
    expect(find.text('New (0)'), findsOneWidget);
    expect(find.text('Preparing (0)'), findsOneWidget);
    expect(find.text('Ready (0)'), findsOneWidget);
  });

  testWidgets('the notice banner renders under an overlay and dismisses', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionProvider.overrideWith((ref) => Stream.value(const AuthSignedOut())),
          nowProvider.overrideWith((ref) => Stream.value(DateTime(2026, 11, 22, 14))),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) {
            return Overlay(
              initialEntries: [
                OverlayEntry(
                  builder: (context) => NoticeHost(child: child ?? const SizedBox.shrink()),
                ),
              ],
            );
          },
          home: const Scaffold(body: SizedBox.shrink()),
        ),
      ),
    );
    await tester.pump();

    final container = ProviderScope.containerOf(tester.element(find.byType(NoticeHost)));
    container.read(noticeProvider.notifier).show('Order ready', 'Token 007 is ready for pickup.');
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Order ready'), findsOneWidget);
    expect(find.text('Token 007 is ready for pickup.'), findsOneWidget);
    expect(find.byTooltip('Dismiss'), findsOneWidget);

    await tester.tap(find.byTooltip('Dismiss'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Order ready'), findsNothing);
  });
}
