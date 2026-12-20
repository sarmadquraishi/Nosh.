/// The placeholder stored by an older cart when the restaurant name had not loaded.
const String missingRestaurantLabel = 'this restaurant';

class TicketHeading {
  const TicketHeading({required this.title, this.cafeteria});

  final String title;
  final String? cafeteria;
}

/// Restaurant name, with the cafeteria underneath. Old orders that have no
/// restaurant name (or the old placeholder) fall back to the cafeteria.
TicketHeading ticketHeading({
  required String restaurantName,
  required String cafeteriaName,
}) {
  final restaurant = restaurantName.trim();
  final cafeteria = cafeteriaName.trim();
  final missing = restaurant.isEmpty || restaurant == missingRestaurantLabel;
  if (missing) {
    return TicketHeading(title: cafeteria.isEmpty ? 'Order' : cafeteria);
  }
  final showHall = cafeteria.isNotEmpty && cafeteria != restaurant;
  return TicketHeading(
    title: restaurant,
    cafeteria: showHall ? cafeteria : null,
  );
}

/// One place name for a completed ticket. A real restaurant name wins.
/// Otherwise the cafeteria name is the whole label, never both.
String completedPlaceLabel({
  required String restaurantName,
  required String cafeteriaName,
}) {
  return ticketHeading(
    restaurantName: restaurantName,
    cafeteriaName: cafeteriaName,
  ).title;
}
