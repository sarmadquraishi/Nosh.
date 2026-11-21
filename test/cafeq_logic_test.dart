import 'package:cafeq/core/utils/cart_math.dart';
import 'package:cafeq/core/utils/order_codes.dart';
import 'package:cafeq/core/utils/wait_time.dart';
import 'package:cafeq/models/order_status.dart';
import 'package:cafeq/models/order_ticket.dart';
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

  test('busy count includes pending and preparing tickets only', () {
    final tickets = [
      _ticket('a', OrderStatus.pending),
      _ticket('b', OrderStatus.preparing),
      _ticket('c', OrderStatus.ready),
      _ticket('d', OrderStatus.cancelled),
    ];
    expect(countBusyTickets(tickets), 2);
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

OrderTicket _ticket(String id, OrderStatus status) {
  return OrderTicket(id: id, cafeteriaId: 'cafe', status: status);
}
