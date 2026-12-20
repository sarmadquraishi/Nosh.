// Placeholder generated because flutterfire configure output was not in the
// workspace. Replace this file by running `flutterfire configure`.
// ignore_for_file: lines_longer_than_80_chars

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        return linux;
      default:
        return android;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCXVeci5pjBKlFzYgGQwAJsHfhz1YdZYU0',
    appId: '1:682741375181:android:9c04ee2009cce273c00984',
    messagingSenderId: '682741375181',
    projectId: 'cafeteria-app-85fe3',
    storageBucket: 'cafeteria-app-85fe3.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDUMMYKEYFORCOMPILEONLY000000000',
    appId: '1:000000000000:ios:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'cafeq-demo',
    storageBucket: 'cafeq-demo.appspot.com',
    iosBundleId: 'edu.airuniversity.cafeq.cafeq',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyDUMMYKEYFORCOMPILEONLY000000000',
    appId: '1:000000000000:ios:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'cafeq-demo',
    storageBucket: 'cafeq-demo.appspot.com',
    iosBundleId: 'edu.airuniversity.cafeq.cafeq',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAblrzR9a0JEelcSXwR_T0UjfgDof3g7NE',
    appId: '1:682741375181:web:fd7bd611dc2d4e86c00984',
    messagingSenderId: '682741375181',
    projectId: 'cafeteria-app-85fe3',
    authDomain: 'cafeteria-app-85fe3.firebaseapp.com',
    storageBucket: 'cafeteria-app-85fe3.firebasestorage.app',
  );
  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyDUMMYKEYFORCOMPILEONLY000000000',
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'cafeq-demo',
    authDomain: 'cafeq-demo.firebaseapp.com',
    storageBucket: 'cafeq-demo.appspot.com',
  );

  static const FirebaseOptions linux = FirebaseOptions(
    apiKey: 'AIzaSyDUMMYKEYFORCOMPILEONLY000000000',
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'cafeq-demo',
    authDomain: 'cafeq-demo.firebaseapp.com',
    storageBucket: 'cafeq-demo.appspot.com',
  );
}
