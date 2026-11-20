abstract final class MenuCategories {
  static const ordered = <String>[
    'Rice',
    'Burgers',
    'Sandwiches',
    'Chai',
    'Coffee',
    'Snacks',
    'Drinks',
  ];

  static int rank(String category) {
    final index = ordered.indexOf(category);
    return index < 0 ? ordered.length : index;
  }
}
