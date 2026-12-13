import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum Reachability { checking, online, offline }

class ConnectivityCubit extends Cubit<Reachability> {
  ConnectivityCubit({
    required this.probe,
    Stream<List<ConnectivityResult>>? changes,
    Duration pollInterval = const Duration(seconds: 15),
  }) : super(Reachability.checking) {
    _subscription = (changes ?? Connectivity().onConnectivityChanged).listen((results) {
      if (results.isEmpty || results.every((result) => result == ConnectivityResult.none)) {
        ++_request;
        emit(Reachability.offline);
      } else {
        unawaited(check());
      }
    });
    _poll = Timer.periodic(pollInterval, (_) => unawaited(check()));
    unawaited(check());
  }
  final Future<bool> Function() probe;
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _poll;
  int _request = 0;

  Future<void> check() async {
    if (isClosed) return;
    final request = ++_request;
    var reachable = false;
    try {
      reachable = await probe().timeout(const Duration(seconds: 5));
    } catch (_) {
      reachable = false;
    }
    if (!isClosed && request == _request) emit(reachable ? Reachability.online : Reachability.offline);
  }

  @override
  Future<void> close() async {
    ++_request;
    _poll?.cancel();
    await _subscription?.cancel();
    await super.close();
  }
}
