/// How many restaurants one checkout may include.
///
/// A checkout is one Firestore transaction. Security rules may call `get` and
/// `getAfter` at most 20 times in that transaction, and 10 times on each
/// document. Each restaurant writes a counter, an order, and a ticket:
/// the counter reads the user, the order reads the user and the counter,
/// and the ticket reads the user and the order. That is 5 reads.
/// Three restaurants stay at 15. Four would sit on the limit of 20, and five
/// would be denied, so the cart stops at three.
const int maxRestaurantsPerCheckout = 3;
