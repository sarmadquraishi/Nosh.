import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/cafeteria.dart';
import '../models/menu_item.dart';

/// Inserts three cafeterias and a realistic PKR menu for each.
class DevSeedService {
  DevSeedService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<void> seedDemo() async {
    final batch = _db.batch();
    for (final cafeteria in _cafeterias) {
      batch.set(
        _db.collection('cafeterias').doc(cafeteria.id),
        cafeteria.toMap(),
      );
    }
    for (final item in _menuItems()) {
      batch.set(_db.collection('menuItems').doc(item.id), item.toMap());
    }
    await batch.commit();
  }
}

const String _hallImage =
    'https://images.unsplash.com/photo-1567521464027-f127ff144326?auto=format&fit=crop&w=1200&q=60';
const String _cafeImage =
    'https://images.unsplash.com/photo-1554118811-1e0d58224f24?auto=format&fit=crop&w=1200&q=60';
const String _nightImage =
    'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?auto=format&fit=crop&w=1200&q=60';

const Map<String, String> _categoryImages = {
  'Rice':
      'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?auto=format&fit=crop&w=800&q=60',
  'Burgers':
      'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=800&q=60',
  'Sandwiches':
      'https://images.unsplash.com/photo-1528735602780-2552fd46c7af?auto=format&fit=crop&w=800&q=60',
  'Chai':
      'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?auto=format&fit=crop&w=800&q=60',
  'Coffee':
      'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?auto=format&fit=crop&w=800&q=60',
  'Snacks':
      'https://images.unsplash.com/photo-1601050690597-df0568f70950?auto=format&fit=crop&w=800&q=60',
  'Drinks':
      'https://images.unsplash.com/photo-1437418747212-8d9709afab22?auto=format&fit=crop&w=800&q=60',
};

const List<Cafeteria> _cafeterias = [
  Cafeteria(
    id: 'cafe_main_mess',
    name: 'Main Mess',
    location: 'Block A dining hall',
    description: 'Everyday plates, biryani, and doodh patti.',
    imageUrl: _hallImage,
    openMinutes: 8 * 60,
    closeMinutes: 21 * 60,
    avgPrepMinutes: 4,
    activeOrderCount: 0,
    isOpen: true,
  ),
  Cafeteria(
    id: 'cafe_central',
    name: 'Central Café',
    location: 'Academic block, ground floor',
    description: 'Burgers, coffee, and a quick bite between classes.',
    imageUrl: _cafeImage,
    openMinutes: 9 * 60,
    closeMinutes: 22 * 60,
    avgPrepMinutes: 3,
    activeOrderCount: 0,
    isOpen: true,
  ),
  Cafeteria(
    id: 'cafe_night_bites',
    name: 'Night Bites',
    location: 'Hostel lawn',
    description: 'Late plates and chai after the library closes.',
    imageUrl: _nightImage,
    openMinutes: 12 * 60,
    closeMinutes: 23 * 60,
    avgPrepMinutes: 3,
    activeOrderCount: 0,
    isOpen: true,
  ),
];

List<MenuItem> _menuItems() {
  final items = <MenuItem>[];
  for (final entry in _menus.entries) {
    final cafeteriaId = entry.key;
    for (final seed in entry.value) {
      final slug = seed.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
      items.add(
        MenuItem(
          id: '${cafeteriaId}_$slug',
          cafeteriaId: cafeteriaId,
          name: seed.name,
          description: seed.description,
          category: seed.category,
          price: seed.price,
          isVeg: seed.veg,
          isAvailable: seed.available,
          imageUrl: _categoryImages[seed.category] ?? '',
        ),
      );
    }
  }
  return items;
}

class _SeedItem {
  const _SeedItem({
    required this.name,
    required this.category,
    required this.price,
    required this.veg,
    required this.description,
    this.available = true,
  });

  final String name;
  final String category;
  final int price;
  final bool veg;
  final String description;
  final bool available;
}

const Map<String, List<_SeedItem>> _menus = {
  'cafe_main_mess': [
    _SeedItem(name: 'Chicken Biryani', category: 'Rice', price: 280, veg: false, description: 'Campus-style biryani with raita.'),
    _SeedItem(name: 'Beef Pulao', category: 'Rice', price: 300, veg: false, description: 'Slow-cooked beef pulao, mild spices.'),
    _SeedItem(name: 'Daal Chawal', category: 'Rice', price: 180, veg: true, description: 'Masoor daal with steamed rice.'),
    _SeedItem(name: 'Zinger Burger', category: 'Burgers', price: 350, veg: false, description: 'Crispy fillet, slaw, and sauce.'),
    _SeedItem(name: 'Chapli Burger', category: 'Burgers', price: 320, veg: false, description: 'Chapli patty, onion, and chutney.'),
    _SeedItem(name: 'Grilled Chicken Sandwich', category: 'Sandwiches', price: 290, veg: false, description: 'Grilled breast on toasted bread.'),
    _SeedItem(name: 'Cheese Sandwich', category: 'Sandwiches', price: 220, veg: true, description: 'Melted cheese and herbs.'),
    _SeedItem(name: 'Doodh Patti', category: 'Chai', price: 80, veg: true, description: 'Strong milk tea, not too sweet.'),
    _SeedItem(name: 'Kashmiri Chai', category: 'Chai', price: 120, veg: true, description: 'Pink tea with crushed pistachios.'),
    _SeedItem(name: 'Cappuccino', category: 'Coffee', price: 250, veg: true, description: 'Espresso with a thick foam cap.'),
    _SeedItem(name: 'Samosa', category: 'Snacks', price: 60, veg: true, description: 'Two potato samosas, mint chutney.', available: false),
    _SeedItem(name: 'Mint Lemonade', category: 'Drinks', price: 140, veg: true, description: 'Fresh lime, mint, and ice.'),
  ],
  'cafe_central': [
    _SeedItem(name: 'Egg Fried Rice', category: 'Rice', price: 320, veg: false, description: 'Wok-fried rice with egg and spring onion.'),
    _SeedItem(name: 'Chicken Fried Rice', category: 'Rice', price: 380, veg: false, description: 'Chicken, soy, and scrambled egg.'),
    _SeedItem(name: 'Veg Fried Rice', category: 'Rice', price: 280, veg: true, description: 'Seasonal vegetables and fried rice.'),
    _SeedItem(name: 'Classic Beef Burger', category: 'Burgers', price: 420, veg: false, description: 'Beef patty, cheddar, and pickles.'),
    _SeedItem(name: 'Crispy Chicken Burger', category: 'Burgers', price: 390, veg: false, description: 'Buttermilk crunch and lettuce.'),
    _SeedItem(name: 'Club Sandwich', category: 'Sandwiches', price: 360, veg: false, description: 'Chicken, egg, and toasted triple deck.'),
    _SeedItem(name: 'Paneer Tikka Sandwich', category: 'Sandwiches', price: 300, veg: true, description: 'Tikka paneer and peppers.'),
    _SeedItem(name: 'Karak Chai', category: 'Chai', price: 90, veg: true, description: 'Extra strong, small cup.'),
    _SeedItem(name: 'Elaichi Chai', category: 'Chai', price: 90, veg: true, description: 'Cardamom milk tea.'),
    _SeedItem(name: 'Cafe Latte', category: 'Coffee', price: 280, veg: true, description: 'Smooth espresso and hot milk.'),
    _SeedItem(name: 'Masala Fries', category: 'Snacks', price: 180, veg: true, description: 'Fries tossed with chaat masala.'),
    _SeedItem(name: 'Cold Coffee', category: 'Drinks', price: 260, veg: true, description: 'Blended coffee over ice.'),
  ],
  'cafe_night_bites': [
    _SeedItem(name: 'Biryani Box', category: 'Rice', price: 320, veg: false, description: 'Chicken biryani packed for the hostel.'),
    _SeedItem(name: 'Masala Rice', category: 'Rice', price: 240, veg: true, description: 'Spiced rice with fried onion.'),
    _SeedItem(name: 'Seekh Platter Rice', category: 'Rice', price: 450, veg: false, description: 'Two seekh kebabs over rice.'),
    _SeedItem(name: 'Smash Burger', category: 'Burgers', price: 450, veg: false, description: 'Smashed beef, cheese, and sauce.'),
    _SeedItem(name: 'Spicy Zinger', category: 'Burgers', price: 400, veg: false, description: 'Hot crispy fillet and slaw.'),
    _SeedItem(name: 'Chicken Mayo Roll', category: 'Sandwiches', price: 250, veg: false, description: 'Paratha roll with chicken mayo.'),
    _SeedItem(name: 'Veg Club', category: 'Sandwiches', price: 270, veg: true, description: 'Grilled veg, cheese, and chutney.'),
    _SeedItem(name: 'Night Chai', category: 'Chai', price: 70, veg: true, description: 'The late-study cup.'),
    _SeedItem(name: 'Adrak Chai', category: 'Chai', price: 70, veg: true, description: 'Ginger tea, lightly sweet.'),
    _SeedItem(name: 'Americano', category: 'Coffee', price: 220, veg: true, description: 'Long espresso, no milk.'),
    _SeedItem(name: 'Chicken Nuggets', category: 'Snacks', price: 280, veg: false, description: 'Six nuggets and dip.'),
    _SeedItem(name: 'Soft Drink', category: 'Drinks', price: 120, veg: true, description: 'Chilled can, 250 ml.'),
  ],
};
