import 'package:flutter/material.dart';

/// Consistent floating snackbars. Callers pass a message, not a style.
abstract final class AppSnack {
  static void show(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}
