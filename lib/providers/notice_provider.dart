import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/notification_service.dart';
import 'auth_provider.dart';

class AppNotice {
  const AppNotice({required this.title, required this.body});

  final String title;
  final String body;
}

class NoticeController extends Notifier<AppNotice?> {
  Timer? _timer;

  @override
  AppNotice? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  void show(String title, String body) {
    _timer?.cancel();
    state = AppNotice(title: title, body: body);
    _timer = Timer(const Duration(seconds: 5), () {
      state = null;
    });
  }

  void dismiss() {
    _timer?.cancel();
    state = null;
  }
}

final noticeProvider = NotifierProvider<NoticeController, AppNotice?>(
  NoticeController.new,
);

final pendingTicketProvider = NotifierProvider<PendingTicketController, String?>(
  PendingTicketController.new,
);

class PendingTicketController extends Notifier<String?> {
  @override
  String? build() => null;

  void open(String orderId) => state = orderId;

  void clear() => state = null;
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  final service = NotificationService();
  ref.onDispose(service.dispose);
  return service;
});

final notificationBindProvider = Provider<void>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return;
  final service = ref.watch(notificationServiceProvider);
  service.bind(
    user: user,
    onForeground: (title, body) {
      ref.read(noticeProvider.notifier).show(title, body);
    },
    onOpened: (orderId) => ref.read(pendingTicketProvider.notifier).open(orderId),
  );
});
