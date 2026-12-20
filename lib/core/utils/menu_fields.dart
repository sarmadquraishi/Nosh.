import '../../models/user_role.dart';

/// A menu photo. A Storage-backed source can be added later without changing the form.
sealed class MenuImageSource {
  const MenuImageSource();

  String get imageUrl;
}

class EmptyMenuImage extends MenuImageSource {
  const EmptyMenuImage();

  @override
  String get imageUrl => '';
}

class NetworkMenuImage extends MenuImageSource {
  const NetworkMenuImage(this.url);

  final String url;

  @override
  String get imageUrl => url;
}

/// Empty is allowed. Anything else must be an https URL with a host.
String? validateHttpsImageUrl(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return null;
  final uri = Uri.tryParse(text);
  final host = uri?.host ?? '';
  if (uri == null || uri.scheme != 'https' || host.isEmpty) {
    return 'Use a full https image link.';
  }
  return null;
}

/// Turns the form field into an image source. Null means the text is not a valid link.
MenuImageSource? menuImageFromField(String raw) {
  if (validateHttpsImageUrl(raw) != null) return null;
  final text = raw.trim();
  if (text.isEmpty) return const EmptyMenuImage();
  return NetworkMenuImage(text);
}

/// Whole rupees, at least 1, no decimals or leading zeros.
int? parseMenuPrice(String raw) {
  final text = raw.trim();
  if (!RegExp(r'^[1-9]\d{0,5}$').hasMatch(text)) return null;
  return int.parse(text);
}

bool canEditRestaurantMenu(UserRole role) {
  return role == UserRole.kitchen || role == UserRole.owner || role == UserRole.admin;
}

bool canToggleRestaurantOpen(UserRole role) {
  return role == UserRole.owner || role == UserRole.admin;
}

bool canOpenRestaurantOverview(UserRole role) => role == UserRole.owner || role == UserRole.admin;
