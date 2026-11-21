import 'package:cafeq/models/cafe_order.dart';
import 'package:cafeq/core/utils/cart_math.dart';
import 'package:cafeq/core/utils/order_codes.dart';
import 'package:cafeq/core/utils/wait_time.dart';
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
