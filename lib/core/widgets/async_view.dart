import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'empty_view.dart';
import 'error_view.dart';
import 'loading_view.dart';

String friendlyDataError(Object error) {
  if (error is FirebaseException) {
    if (error.code == 'permission-denied') {
      return 'You do not have access to this yet.';
    }
    if (error.code == 'failed-precondition') {
      return 'Firestore needs an index before this list can load. Deploy the indexes, then try again.';
    }
    final detail = error.message?.trim();
    if (detail != null && detail.isNotEmpty) return detail;
  }
  return 'We could not load this. Check your connection and try again.';
}

/// Loading, error, empty, and data for any [AsyncValue].
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    required this.value,
    required this.data,
    this.onRetry,
    this.isEmpty,
    this.emptyTitle = 'Nothing here',
    this.emptyMessage = 'Check back in a little while.',
    this.emptyIcon = Icons.inbox_rounded,
    super.key,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;
  final bool Function(T data)? isEmpty;
  final String emptyTitle;
  final String emptyMessage;
  final IconData emptyIcon;

  @override
  Widget build(BuildContext context) {
    return value.when(
      skipLoadingOnReload: true,
      loading: () => const LoadingView(),
      error: (error, _) => ErrorView(
        message: friendlyDataError(error),
        onRetry: onRetry,
      ),
      data: (payload) {
        if (isEmpty != null && isEmpty!(payload)) {
          return EmptyView(
            icon: emptyIcon,
            title: emptyTitle,
            message: emptyMessage,
          );
        }
        return data(payload);
      },
    );
  }
}
