import '../../models/menu_item.dart';
import '../constants/menu_categories.dart';

List<MenuItem> filterMenu(
  List<MenuItem> items, {
  required String query,
  String? category,
}) {
  final needle = query.trim().toLowerCase();
  final filtered = items.where((item) {
    final categoryOk = category == null || item.category == category;
    if (!categoryOk) return false;
    if (needle.isEmpty) return true;
    return item.name.toLowerCase().contains(needle) ||
        item.description.toLowerCase().contains(needle) ||
        item.category.toLowerCase().contains(needle);
  }).toList();
  filtered.sort((a, b) {
    final byCategory = MenuCategories.rank(a.category).compareTo(
      MenuCategories.rank(b.category),
    );
    if (byCategory != 0) return byCategory;
    return a.name.compareTo(b.name);
  });
  return filtered;
}
