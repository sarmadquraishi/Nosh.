import 'dart:math';
import 'dart:typed_data';

import 'package:cafeq/core/utils/cart_math.dart';
import 'package:cafeq/core/utils/payment_flow.dart';
import 'package:cafeq/core/utils/pickup_code.dart';
import 'package:cafeq/core/utils/proof_image.dart';
import 'package:cafeq/models/payment.dart';
import 'package:image/image.dart' as img;
import 'package:cafeq/core/utils/checkout_guard.dart';
import 'package:cafeq/core/utils/checkout_plan.dart';
import 'package:cafeq/core/utils/formatters.dart';
import 'package:cafeq/core/utils/kitchen_history.dart';
import 'package:cafeq/core/utils/kitchen_lanes.dart';
import 'package:cafeq/core/utils/menu_fields.dart';
import 'package:cafeq/core/utils/order_codes.dart';
import 'package:cafeq/core/utils/wait_tone.dart';
import 'package:cafeq/services/dev_seed_service.dart';
import 'package:cafeq/core/utils/order_history.dart';
import 'package:cafeq/core/utils/ticket_heading.dart';
import 'package:cafeq/core/utils/wait_time.dart';
import 'package:cafeq/models/cafe_order.dart';
import 'package:cafeq/models/cart.dart';
import 'package:cafeq/models/menu_item.dart';
import 'package:cafeq/models/order_status.dart';
import 'package:cafeq/models/order_ticket.dart';
import 'package:cafeq/models/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formatToken pads a daily token to three digits', () {
    expect(formatToken(7), '007');
    expect(formatToken(42), '042');
    expect(formatToken(128), '128');
    expect(formatToken(-3), '000');
  });

  test('wait time is active orders times average prep minutes', () {
    expect(estimateWaitMinutes(activeOrders: 0, avgPrepMinutes: 3), 0);
    expect(estimateWaitMinutes(activeOrders: 4, avgPrepMinutes: 3), 12);
    expect(estimateWaitMinutes(activeOrders: 2, avgPrepMinutes: 0), 6);
    expect(estimateWaitMinutes(activeOrders: -1, avgPrepMinutes: 5), 0);
  });

  test('busy count includes due kitchen tickets and skips far scheduled ones', () {
    final now = DateTime(2026, 11, 21, 12);
    final tickets = [
      _ticket('now', OrderStatus.pending),
      _ticket('prep', OrderStatus.preparing),
      _ticket('soon', OrderStatus.pending, now.add(const Duration(minutes: 10))),
      _ticket('later', OrderStatus.pending, now.add(const Duration(minutes: 11))),
      _ticket('past', OrderStatus.preparing, now.subtract(const Duration(minutes: 5))),
      _ticket('ready', OrderStatus.ready, now),
      _ticket('cancelled', OrderStatus.cancelled),
    ];
    expect(countBusyTickets(tickets, now), 4);
    expect(countsTowardWait(tickets[3], now), isFalse);
  });

  test('a pending createdAt sorts as newest and does not use the device clock', () {
    final pending = CafeOrder.fromMap(
      'new',
      const {'status': 'pending', 'userId': 'student'},
      createdAtIsPending: true,
    );
    final committed = CafeOrder.fromMap('old', {
      'status': 'ready',
      'userId': 'student',
      'createdAt': DateTime(2026, 1, 1, 8),
    });
    expect(pending, isNotNull);
    expect(committed, isNotNull);
    expect(pending!.createdAtIsPending, isTrue);
    expect(pending.createdAt, DateTime.fromMillisecondsSinceEpoch(0));
    expect(compareOrders(pending, committed!, newestFirst: true), lessThan(0));
    expect(compareOrders(pending, committed, newestFirst: false), greaterThan(0));
  });

  test('students and faculty cannot open portal routes', () {
    for (final role in [UserRole.student, UserRole.faculty]) {
      expect(role.ownsPath('/student/home'), isTrue);
      expect(role.ownsPath('/kitchen'), isFalse);
      expect(role.ownsPath('/kitchen/scan'), isFalse);
      expect(role.ownsPath('/owner'), isFalse);
      expect(role.ownsPath('/admin/dashboard'), isFalse);
      expect(role.homePath, '/student/home');
    }
    expect(UserRole.kitchen.ownsPath('/kitchen/scan'), isTrue);
    expect(UserRole.admin.ownsPath('/student/home'), isFalse);
  });

  test('cart total sums each line price times quantity', () {
    expect(lineTotal(price: 80, quantity: 3), 240);
    expect(
      cartTotal(const [
        (price: 100, quantity: 2),
        (price: 50, quantity: 1),
      ]),
      250,
    );
    expect(cartTotal(const []), 0);
  });

  test('a cart splits into one order per restaurant with its own token', () {
    final spice = _item(
      id: 'spice_biryani',
      restaurantId: 'rest_main_spice',
      cafeteriaId: 'cafe_main_mess',
      name: 'Chicken Biryani',
      price: 250,
    );
    final grill = _item(
      id: 'grill_samosa',
      restaurantId: 'rest_main_grill',
      cafeteriaId: 'cafe_main_mess',
      name: 'Samosa',
      price: 80,
    );
    final lines = [
      _line(spice, 1, restaurantName: 'Spice Route', cafeteriaName: 'Main Mess'),
      _line(grill, 2, restaurantName: 'Grill Counter', cafeteriaName: 'Main Mess'),
    ];
    final groups = groupCartLines(lines);
    expect(groups.map((group) => group.restaurantId), [
      'rest_main_spice',
      'rest_main_grill',
    ]);
    expect(groups.map((group) => group.subtotal), [250, 160]);
    expect(
      cartTotal(lines.map((line) => (price: line.item.price, quantity: line.quantity))),
      410,
    );

    final when = DateTime(2026, 11, 21, 13);
    final plans = planCheckout(
      groups: groups,
      lastTokenByRestaurant: const {'rest_main_spice': 4},
      now: when,
      orderGroupId: 'group-1',
    );
    expect(plans, hasLength(2));
    expect(plans.every((plan) => plan.orderGroupId == 'group-1'), isTrue);
    expect(plans[0].tokenNo, 5);
    expect(plans[0].total, 250);
    expect(plans[0].counterId, 'rest_main_spice_20261121');
    expect(plans[1].tokenNo, 1);
    expect(plans[1].total, 160);
    expect(plans[1].counterId, 'rest_main_grill_20261121');
    expect(plans[0].restaurantName, 'Spice Route');
    expect(plans[1].cafeteriaName, 'Main Mess');
  });

  test('a closed restaurant or a sold-out item blocks checkout', () {
    final now = DateTime(2026, 11, 21, 13);
    final biryani = _item(
      id: 'spice_biryani',
      restaurantId: 'rest_main_spice',
      cafeteriaId: 'cafe_main_mess',
      name: 'Chicken Biryani',
      price: 250,
    );
    final samosa = _item(
      id: 'grill_samosa',
      restaurantId: 'rest_main_grill',
      cafeteriaId: 'cafe_main_mess',
      name: 'Samosa',
      price: 80,
    );
    final lines = [
      _line(biryani, 1, restaurantName: 'Spice Route', cafeteriaName: 'Main Mess'),
      _line(samosa, 1, restaurantName: 'Grill Counter', cafeteriaName: 'Main Mess'),
    ];
    final open = [
      _place('rest_main_spice', isOpen: true),
      _place('rest_main_grill', isOpen: true),
    ];

    expect(
      checkoutBlocks(
        lines: lines,
        restaurants: open,
        availabilityByItemId: const {'spice_biryani': true, 'grill_samosa': true},
        now: now,
      ),
      isEmpty,
    );

    final closed = checkoutBlocks(
      lines: lines,
      restaurants: [
        _place('rest_main_spice', isOpen: false),
        _place('rest_main_grill', isOpen: true),
      ],
      availabilityByItemId: const {'spice_biryani': true, 'grill_samosa': true},
      now: now,
    );
    expect(closed, hasLength(1));
    expect(closed.single.restaurantId, 'rest_main_spice');
    expect(closed.single.itemId, isNull);
    expect(closed.single.message, contains('closed'));

    final soldOut = checkoutBlocks(
      lines: lines,
      restaurants: open,
      availabilityByItemId: const {'spice_biryani': true, 'grill_samosa': false},
      now: now,
    );
    expect(soldOut, hasLength(1));
    expect(soldOut.single.itemId, 'grill_samosa');
    expect(soldOut.single.message, contains('sold out'));

    final late = DateTime(2026, 11, 21, 22);
    expect(
      checkoutBlocks(
        lines: [lines.first],
        restaurants: [_place('rest_main_spice', isOpen: true)],
        availabilityByItemId: const {'spice_biryani': true},
        now: late,
      ),
      isNotEmpty,
    );
    expect(
      checkoutBlocks(
        lines: [lines.first],
        restaurants: [_place('rest_main_spice', isOpen: true)],
        availabilityByItemId: const {'spice_biryani': true},
        now: late,
        checkHours: false,
      ),
      isEmpty,
    );
  });

  test('orders that share a group stay next to each other and are not merged', () {
    final newer = _historyOrder('new', 'g2', DateTime(2026, 11, 21, 14), 'Wok');
    final togetherA = _historyOrder(
      'a',
      'g1',
      DateTime(2026, 11, 21, 12),
      'Spice Route',
      total: 250,
    );
    final togetherB = _historyOrder(
      'b',
      'g1',
      DateTime(2026, 11, 21, 12),
      'Grill Counter',
      total: 160,
    );
    final older = _historyOrder('old', '', DateTime(2026, 11, 21, 9), 'Night Kitchen');
    final pending = CafeOrder.fromMap(
      'pending',
      const {
        'status': 'pending',
        'userId': 'student',
        'orderGroupId': 'g1',
        'restaurantName': 'Spice Route',
        'cafeteriaName': 'Main Mess',
      },
      createdAtIsPending: true,
    )!;

    final rows = buildOrderHistory([older, togetherB, newer, togetherA]);
    expect(rows.map((row) => row.order.id), ['new', 'b', 'a', 'old']);
    expect(rows.map((row) => row.placedTogether), [false, true, true, false]);
    expect(rows[1].order.total, 160);
    expect(rows[2].order.total, 250);
    expect(rows, hasLength(4));

    final withPending = buildOrderHistory([older, togetherB, pending]);
    expect(withPending.map((row) => row.order.id), ['pending', 'b', 'old']);
    expect(withPending[0].placedTogether, isTrue);
    expect(withPending[1].placedTogether, isTrue);

    final heading = ticketHeading(
      restaurantName: 'Spice Route',
      cafeteriaName: 'Main Mess',
    );
    expect(heading.title, 'Spice Route');
    expect(heading.cafeteria, 'Main Mess');
    expect(
      ticketHeading(restaurantName: '', cafeteriaName: 'Main Mess').title,
      'Main Mess',
    );
    expect(
      ticketHeading(restaurantName: 'this restaurant', cafeteriaName: 'Central Café').title,
      'Central Café',
    );
  });

  test('menu price and https image links are validated', () {
    expect(parseMenuPrice('250'), 250);
    expect(parseMenuPrice('0'), isNull);
    expect(parseMenuPrice('12.5'), isNull);
    expect(parseMenuPrice('012'), isNull);
    expect(parseMenuPrice(''), isNull);

    expect(validateHttpsImageUrl(''), isNull);
    expect(validateHttpsImageUrl('https://images.example.com/biryani.jpg'), isNull);
    expect(validateHttpsImageUrl('http://images.example.com/biryani.jpg'), isNotNull);
    expect(menuImageFromField('')!.imageUrl, '');
    expect(
      menuImageFromField('https://images.example.com/biryani.jpg')?.imageUrl,
      'https://images.example.com/biryani.jpg',
    );
    expect(menuImageFromField('notaurl'), isNull);
  });

  test('queue colours change at 5 and 15 minutes', () {
    expect(waitToneFor(const Duration(minutes: 4, seconds: 59)), WaitTone.fresh);
    expect(waitToneFor(const Duration(minutes: 5)), WaitTone.aging);
    expect(waitToneFor(const Duration(minutes: 14, seconds: 59)), WaitTone.aging);
    expect(waitToneFor(const Duration(minutes: 15)), WaitTone.late);
  });

  test('kitchen can edit the menu but cannot open or close the restaurant', () {
    expect(canEditRestaurantMenu(UserRole.kitchen), isTrue);
    expect(canEditRestaurantMenu(UserRole.owner), isTrue);
    expect(canEditRestaurantMenu(UserRole.student), isFalse);
    expect(canToggleRestaurantOpen(UserRole.kitchen), isFalse);
    expect(canToggleRestaurantOpen(UserRole.owner), isTrue);
    expect(canToggleRestaurantOpen(UserRole.admin), isTrue);
    expect(canOpenRestaurantOverview(UserRole.kitchen), isFalse);
    expect(canOpenRestaurantOverview(UserRole.owner), isTrue);
    expect(canOpenRestaurantOverview(UserRole.faculty), isFalse);
  });

  test('a scheduled order joins New at the 10-minute boundary', () {
    final now = DateTime(2026, 11, 22, 12);
    final before = _kitchenOrder(
      id: 'before',
      status: OrderStatus.pending,
      createdAt: now.subtract(const Duration(hours: 1)),
      pickupTime: now.add(const Duration(minutes: 10, seconds: 1)),
    );
    final atBoundary = _kitchenOrder(
      id: 'at',
      status: OrderStatus.pending,
      createdAt: now.subtract(const Duration(hours: 1)),
      pickupTime: now.add(const Duration(minutes: 10)),
    );
    final after = _kitchenOrder(
      id: 'after',
      status: OrderStatus.pending,
      createdAt: now.subtract(const Duration(hours: 1)),
      pickupTime: now.add(const Duration(minutes: 9, seconds: 59)),
    );

    expect(isScheduledAhead(before, now), isTrue);
    expect(isPromotedScheduled(before, now), isFalse);
    expect(columnFor(before, now), KitchenColumn.upcoming);

    expect(isScheduledAhead(atBoundary, now), isFalse);
    expect(isPromotedScheduled(atBoundary, now), isTrue);
    expect(columnFor(atBoundary, now), KitchenColumn.fresh);

    expect(isScheduledAhead(after, now), isFalse);
    expect(isPromotedScheduled(after, now), isTrue);
    expect(columnFor(after, now), KitchenColumn.fresh);

    final due = newlyPromotedOrders(
      previouslyScheduledIds: {'before'},
      orders: [before, atBoundary, after],
      now: now.add(const Duration(seconds: 2)),
    );
    expect(due.map((order) => order.id), ['before']);
  });

  test('promoted scheduled orders stay above older walk-in tickets', () {
    final now = DateTime(2026, 11, 22, 12);
    final laterPickup = _kitchenOrder(
      id: 'later',
      status: OrderStatus.pending,
      createdAt: now.subtract(const Duration(hours: 3)),
      pickupTime: now.add(const Duration(minutes: 8)),
    );
    final soonerPickup = _kitchenOrder(
      id: 'sooner',
      status: OrderStatus.pending,
      createdAt: now.subtract(const Duration(minutes: 5)),
      pickupTime: now.add(const Duration(minutes: 2)),
    );
    final olderWalkIn = _kitchenOrder(
      id: 'older',
      status: OrderStatus.pending,
      createdAt: now.subtract(const Duration(minutes: 40)),
    );
    final newerWalkIn = _kitchenOrder(
      id: 'newer',
      status: OrderStatus.pending,
      createdAt: now.subtract(const Duration(minutes: 10)),
    );
    final stillScheduled = _kitchenOrder(
      id: 'far',
      status: OrderStatus.pending,
      createdAt: now.subtract(const Duration(hours: 2)),
      pickupTime: now.add(const Duration(hours: 2)),
    );

    final lane = ordersInColumn(
      [laterPickup, olderWalkIn, stillScheduled, newerWalkIn, soonerPickup],
      KitchenColumn.fresh,
      now,
    );
    expect(lane.map((order) => order.id), ['sooner', 'later', 'older', 'newer']);
  });

  test('long waits format as hours and minutes', () {
    expect(
      formatKitchenDuration(const Duration(hours: 18, minutes: 37, seconds: 32)),
      '18h 37m',
    );
    expect(formatKitchenDuration(const Duration(hours: 2)), '2h');
    expect(formatKitchenDuration(const Duration(minutes: 4, seconds: 5)), '4m 5s');
    expect(formatKitchenDuration(const Duration(seconds: 12)), '12s');
    expect(formatKitchenDuration(const Duration(seconds: -5)), '0s');
  });

  test('history filters by day and token', () {
    final now = DateTime(2026, 11, 22, 15);
    final today = _kitchenOrder(
      id: 'today',
      status: OrderStatus.collected,
      createdAt: now.subtract(const Duration(hours: 2)),
      collectedAt: now.subtract(const Duration(hours: 1)),
      tokenNo: 7,
    );
    final yesterday = _kitchenOrder(
      id: 'yesterday',
      status: OrderStatus.cancelled,
      createdAt: DateTime(2026, 11, 21, 18),
      tokenNo: 12,
    );
    final withinWeek = _kitchenOrder(
      id: 'week',
      status: OrderStatus.collected,
      createdAt: DateTime(2026, 11, 16, 9),
      collectedAt: DateTime(2026, 11, 16, 10),
      tokenNo: 3,
    );
    final tooOld = _kitchenOrder(
      id: 'old',
      status: OrderStatus.collected,
      createdAt: DateTime(2026, 11, 15, 9),
      collectedAt: DateTime(2026, 11, 15, 10),
      tokenNo: 4,
    );
    final stillOpen = _kitchenOrder(
      id: 'open',
      status: OrderStatus.pending,
      createdAt: now,
      tokenNo: 8,
    );
    final orders = [tooOld, yesterday, today, withinWeek, stillOpen];

    expect(
      filterHistory(orders: orders, window: HistoryWindow.today, now: now).map((order) => order.id),
      ['today'],
    );
    expect(
      filterHistory(orders: orders, window: HistoryWindow.yesterday, now: now)
          .map((order) => order.id),
      ['yesterday'],
    );
    expect(
      filterHistory(orders: orders, window: HistoryWindow.last7Days, now: now)
          .map((order) => order.id),
      ['today', 'yesterday', 'week'],
    );
    expect(
      filterHistory(
        orders: orders,
        window: HistoryWindow.today,
        now: now,
        tokenQuery: '007',
      ).map((order) => order.id),
      ['today'],
    );
    expect(
      filterHistory(
        orders: orders,
        window: HistoryWindow.last7Days,
        now: now,
        tokenQuery: '8',
      ),
      isEmpty,
    );
  });

  test('seeded dishes carry the fields the menu page shows', () {
    final items = demoMenuItems();
    expect(items, isNotEmpty);
    for (final item in items) {
      expect(item.restaurantId, isNotEmpty);
      expect(item.cafeteriaId, isNotEmpty);
      expect(item.name, isNotEmpty);
      expect(item.description, isNotEmpty);
      expect(item.price, greaterThan(0));
      expect(item.category, isNotEmpty);
      expect(item.imageUrl, startsWith('https://'));
    }
  });

  test('payment status only moves along the allowed paths', () {
    expect(
      staffPaymentDecision(from: PaymentStatus.awaitingVerification, to: PaymentStatus.verified),
      PaymentStatus.verified,
    );
    expect(
      staffPaymentDecision(from: PaymentStatus.awaitingVerification, to: PaymentStatus.rejected),
      PaymentStatus.rejected,
    );
    expect(
      staffPaymentDecision(from: PaymentStatus.awaitingVerification, to: PaymentStatus.cashReceived),
      isNull,
    );
    expect(
      staffPaymentDecision(from: PaymentStatus.cashDue, to: PaymentStatus.cashReceived),
      PaymentStatus.cashReceived,
    );
    expect(
      staffPaymentDecision(from: PaymentStatus.unpaid, to: PaymentStatus.verified),
      isNull,
    );
    expect(
      staffPaymentDecision(from: PaymentStatus.verified, to: PaymentStatus.rejected),
      isNull,
    );

    final created = DateTime(2026, 11, 22, 14);
    final unpaid = _paidOrder(
      status: OrderStatus.pending,
      method: PaymentMethod.online,
      pay: PaymentStatus.unpaid,
      createdAt: created,
    );
    expect(hiddenFromKitchen(unpaid), isTrue);
    expect(kitchenMayPrepare(unpaid), isFalse);
    expect(shouldExpireUnpaidOnline(unpaid, created.add(const Duration(minutes: 9))), isFalse);
    expect(shouldExpireUnpaidOnline(unpaid, created.add(const Duration(minutes: 10))), isTrue);
    expect(canStudentCancel(unpaid), isTrue);
    expect(refundNoteForCancel(unpaid), isNull);
    expect(countsAsRevenue(unpaid), isFalse);

    final verified = _paidOrder(
      status: OrderStatus.pending,
      method: PaymentMethod.online,
      pay: PaymentStatus.verified,
      createdAt: created,
    );
    expect(hiddenFromKitchen(verified), isFalse);
    expect(kitchenMayPrepare(verified), isTrue);
    expect(shouldExpireUnpaidOnline(verified, created.add(const Duration(minutes: 30))), isFalse);
    expect(refundNoteForCancel(verified), 'refund pending');
    expect(countsAsRevenue(verified), isTrue);

    final cooking = _paidOrder(
      status: OrderStatus.preparing,
      method: PaymentMethod.online,
      pay: PaymentStatus.verified,
      createdAt: created,
    );
    expect(canStudentCancel(cooking), isFalse);

    final cashDue = _paidOrder(
      status: OrderStatus.pending,
      method: PaymentMethod.counter,
      pay: PaymentStatus.cashDue,
      createdAt: created,
      total: 50,
    );
    expect(hiddenFromKitchen(cashDue), isFalse);
    expect(kitchenMayPrepare(cashDue), isTrue);
    expect(countsAsRevenue(cashDue), isFalse);

    final cashIn = _paidOrder(
      status: OrderStatus.collected,
      method: PaymentMethod.counter,
      pay: PaymentStatus.cashReceived,
      createdAt: created,
      total: 40,
    );
    final cancelled = _paidOrder(
      status: OrderStatus.cancelled,
      method: PaymentMethod.counter,
      pay: PaymentStatus.cashReceived,
      createdAt: created,
      total: 80,
    );
    expect(countsAsRevenue(cashIn), isTrue);
    expect(countsAsRevenue(cancelled), isFalse);
    expect(paidRevenue([verified, cashDue, cashIn, cancelled]), 140);
  });

  test('a proof image is rejected outside the size cap and scaled under it', () {
    expect(proofBytesOk(0), isFalse);
    expect(proofBytesOk(maxProofBytes), isTrue);
    expect(proofBytesOk(maxProofBytes + 1), isFalse);
    final picture = img.Image(width: 1600, height: 900);
    img.fill(picture, color: img.ColorRgb8(200, 80, 20));
    final jpeg = compressProofImage(img.encodePng(picture));
    expect(jpeg, isNotNull);
    expect(proofBytesOk(jpeg!.length), isTrue);
    final decoded = img.decodeImage(jpeg)!;
    expect(decoded.width, lessThanOrEqualTo(maxProofEdge));
    expect(decoded.height, lessThanOrEqualTo(maxProofEdge));
    expect(compressProofImage(Uint8List.fromList([1, 2, 3])), isNull);
  });

  test('pickup codes match only the stored 4 digits and lock after five misses', () {
    final random = Random(7);
    expect(newPickupCode(random), hasLength(4));
    expect(pickupCodeMatches('1234', '1234'), isTrue);
    expect(pickupCodeMatches('123', '1234'), isFalse);
    expect(pickupCodeMatches('1234', '9999'), isFalse);

    final lockout = PickupLockout();
    final start = DateTime(2026, 11, 22, 14);
    for (var attempt = 0; attempt < 4; attempt++) {
      lockout.recordWrong('order', start);
      expect(lockout.isLocked('order', start), isFalse);
    }
    lockout.recordWrong('order', start);
    expect(lockout.isLocked('order', start), isTrue);
    expect(lockout.remaining('order', start), const Duration(seconds: 60));
    expect(lockout.isLocked('order', start.add(const Duration(seconds: 59))), isTrue);
    expect(lockout.isLocked('order', start.add(const Duration(seconds: 60))), isFalse);

    final ready = _paidOrder(
      status: OrderStatus.ready,
      method: PaymentMethod.online,
      pay: PaymentStatus.verified,
      createdAt: start,
      restaurantId: 'rest',
    );
    expect(
      collectBlock(
        staffRestaurantId: 'rest',
        order: ready,
        cashReceivedChecked: false,
        locked: true,
      ),
      CollectBlock.locked,
    );
    expect(
      collectBlock(
        staffRestaurantId: 'other',
        order: ready,
        cashReceivedChecked: false,
        locked: false,
      ),
      CollectBlock.wrongRestaurant,
    );
    expect(
      collectBlock(
        staffRestaurantId: 'rest',
        order: _paidOrder(
          status: OrderStatus.pending,
          method: PaymentMethod.online,
          pay: PaymentStatus.verified,
          createdAt: start,
        ),
        cashReceivedChecked: false,
        locked: false,
      ),
      CollectBlock.notReady,
    );
    expect(
      collectBlock(
        staffRestaurantId: 'rest',
        order: _paidOrder(
          status: OrderStatus.collected,
          method: PaymentMethod.online,
          pay: PaymentStatus.verified,
          createdAt: start,
        ),
        cashReceivedChecked: false,
        locked: false,
      ),
      CollectBlock.alreadyCollected,
    );
    expect(
      collectBlock(
        staffRestaurantId: 'rest',
        order: _paidOrder(
          status: OrderStatus.ready,
          method: PaymentMethod.online,
          pay: PaymentStatus.awaitingVerification,
          createdAt: start,
        ),
        cashReceivedChecked: false,
        locked: false,
      ),
      CollectBlock.paymentNotVerified,
    );
    final cashDue = _paidOrder(
      status: OrderStatus.ready,
      method: PaymentMethod.counter,
      pay: PaymentStatus.cashDue,
      createdAt: start,
    );
    expect(
      collectBlock(
        staffRestaurantId: 'rest',
        order: cashDue,
        cashReceivedChecked: false,
        locked: false,
      ),
      CollectBlock.cashNotReceived,
    );
    expect(
      collectBlock(
        staffRestaurantId: 'rest',
        order: cashDue,
        cashReceivedChecked: true,
        locked: false,
      ),
      isNull,
    );
    expect(
      collectBlock(
        staffRestaurantId: 'rest',
        order: ready,
        cashReceivedChecked: false,
        locked: false,
      ),
      isNull,
    );
  });
}

CafeOrder _paidOrder({
  required OrderStatus status,
  required PaymentMethod method,
  required PaymentStatus pay,
  required DateTime createdAt,
  int total = 100,
  String restaurantId = 'rest',
}) {
  return CafeOrder(
    id: 'order',
    userId: 'student',
    cafeteriaId: 'cafe',
    cafeteriaName: 'Main Mess',
    restaurantId: restaurantId,
    restaurantName: 'Spice Route',
    items: const [],
    total: total,
    status: status,
    tokenNo: 1,
    counterId: 'counter',
    orderGroupId: 'group',
    createdAt: createdAt,
    notes: '',
    paymentMethod: method,
    paymentStatus: pay,
  );
}

OrderTicket _ticket(String id, OrderStatus status, [DateTime? pickupTime]) {
  return OrderTicket(
    id: id,
    cafeteriaId: 'cafe',
    restaurantId: 'rest',
    status: status,
    pickupTime: pickupTime,
  );
}

MenuItem _item({
  required String id,
  required String restaurantId,
  required String cafeteriaId,
  required String name,
  required int price,
}) {
  return MenuItem(
    id: id,
    cafeteriaId: cafeteriaId,
    restaurantId: restaurantId,
    name: name,
    description: '',
    category: 'Rice',
    price: price,
    isVeg: true,
    isAvailable: true,
    imageUrl: '',
  );
}

CartLine _line(
  MenuItem item,
  int quantity, {
  required String restaurantName,
  required String cafeteriaName,
}) {
  return CartLine(
    item: item,
    quantity: quantity,
    restaurantId: item.restaurantId,
    restaurantName: restaurantName,
    cafeteriaId: item.cafeteriaId,
    cafeteriaName: cafeteriaName,
  );
}

RestaurantSnapshot _place(String id, {required bool isOpen}) {
  return RestaurantSnapshot(
    id: id,
    name: id,
    isOpen: isOpen,
    openMinutes: 8 * 60,
    closeMinutes: 21 * 60,
    avgPrepMinutes: 3,
  );
}

CafeOrder _kitchenOrder({
  required String id,
  required OrderStatus status,
  required DateTime createdAt,
  DateTime? pickupTime,
  DateTime? collectedAt,
  int tokenNo = 1,
  String restaurantName = 'Spice Route',
}) {
  return CafeOrder(
    id: id,
    userId: 'student',
    cafeteriaId: 'cafe',
    cafeteriaName: 'Main Mess',
    restaurantId: 'rest',
    restaurantName: restaurantName,
    items: const [],
    total: 100,
    status: status,
    tokenNo: tokenNo,
    counterId: 'counter',
    orderGroupId: '',
    createdAt: createdAt,
    notes: '',
    pickupTime: pickupTime,
    collectedAt: collectedAt,
  );
}

CafeOrder _historyOrder(
  String id,
  String groupId,
  DateTime createdAt,
  String restaurantName, {
  int total = 100,
}) {
  return CafeOrder.fromMap(id, {
    'status': 'pending',
    'userId': 'student',
    'orderGroupId': groupId,
    'createdAt': createdAt,
    'restaurantName': restaurantName,
    'cafeteriaName': 'Main Mess',
    'tokenNo': 1,
    'total': total,
  })!;
}
