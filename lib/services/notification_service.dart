import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';

class NotificationService {
  NotificationService({
    FirebaseMessaging? messaging,
    FirebaseFirestore? firestore,
  })  : _messaging = messaging ?? FirebaseMessaging.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseMessaging _messaging;
  final FirebaseFirestore _db;
  StreamSubscription<RemoteMessage>? _foreground;
  StreamSubscription<RemoteMessage>? _opened;
  StreamSubscription<String>? _refresh;
  String? _boundUid;
  var _sawInitial = false;
  void Function(String orderId)? _onOpened;

  Future<void> bind({
    required AppUser user,
    required void Function(String title, String body) onForeground,
    required void Function(String orderId) onOpened,
  }) async {
    _onOpened = onOpened;
    if (kIsWeb) return;
    _foreground ??= FirebaseMessaging.onMessage.listen((message) {
      final title = message.notification?.title ?? 'CafeQ';
      final body = message.notification?.body ?? 'You have an update.';
      onForeground(title, body);
    });
    _opened ??= FirebaseMessaging.onMessageOpenedApp.listen(_openFromMessage);
    if (!_sawInitial) {
      _sawInitial = true;
      try {
        final initial = await _messaging.getInitialMessage();
        if (initial != null) _openFromMessage(initial);
      } catch (_) {
        // A missing tap payload should not block sign-in.
      }
    }
    if (_boundUid == user.id) return;
    _boundUid = user.id;
    await _refresh?.cancel();
    try {
      await _messaging.requestPermission();
      // firebase_messaging 17 deprecates getToken in favor of a Firebase
      // Installation ID. The Cloud Function still sends to an FCM token.
      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      await _saveToken(user.id, token, user.fcmToken);
      // ignore: deprecated_member_use
      _refresh = _messaging.onTokenRefresh.listen((next) {
        _saveToken(user.id, next, null);
      });
    } catch (_) {
      _boundUid = null;
    }
  }

  void _openFromMessage(RemoteMessage message) {
    final orderId = message.data['orderId'];
    if (orderId is String && orderId.isNotEmpty) _onOpened?.call(orderId);
  }

  Future<void> _saveToken(String uid, String? token, String? current) async {
    if (token == null || token.isEmpty || token == current) return;
    await _db.collection('users').doc(uid).update({'fcmToken': token});
  }

  Future<void> dispose() async {
    await _foreground?.cancel();
    await _opened?.cancel();
    await _refresh?.cancel();
    _foreground = null;
    _opened = null;
    _refresh = null;
  }
}
