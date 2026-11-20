int lineTotal({required int price, required int quantity}) => price * quantity;

int cartTotal(Iterable<({int price, int quantity})> lines) {
  var total = 0;
  for (final line in lines) {
    total += line.price * line.quantity;
  }
  return total;
}
