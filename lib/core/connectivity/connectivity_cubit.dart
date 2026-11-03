import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum ConnectivityStatus { unknown, online, offline }

/// Network reachability as reported by the OS.
///
/// "Online" means an interface is up, not that the backend is reachable;
/// requests still handle failures. It is used for the offline banner and to
/// retry failed loads when the connection returns.
class ConnectivityCubit extends Cubit<ConnectivityStatus> {
  ConnectivityCubit({Connectivity? connectivity})
    : this.fromStream(
        (connectivity ?? Connectivity()).onConnectivityChanged,
        initial: (connectivity ?? Connectivity()).checkConnectivity(),
      );

  ConnectivityCubit.fromStream(
    Stream<List<ConnectivityResult>> changes, {
    Future<List<ConnectivityResult>>? initial,
  }) : super(ConnectivityStatus.unknown) {
    _subscription = changes.listen(_update);
    if (initial != null) {
      unawaited(initial.then(_update, onError: (Object _) {}));
    }
  }

  late final StreamSubscription<List<ConnectivityResult>> _subscription;

  void _update(List<ConnectivityResult> results) {
    if (isClosed) return;
    final offline =
        results.isEmpty || results.every((r) => r == ConnectivityResult.none);
    emit(offline ? ConnectivityStatus.offline : ConnectivityStatus.online);
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
