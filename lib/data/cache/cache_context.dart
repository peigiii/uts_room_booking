import 'dart:async';

import '../../features/connectivity/connectivity_cubit.dart';
import 'app_cache.dart';

class OfflineActionException implements Exception {
  const OfflineActionException();
  @override
  String toString() => 'Needs internet. Connect and try again.';
}

class NeedsInternetException implements Exception {
  const NeedsInternetException();
  @override
  String toString() => 'Needs internet to show current availability.';
}

class CacheContext {
  CacheContext(this.cache, this.connectivity, this.userId) {
    _connection = connectivity.stream.where((state) => state == Reachability.online).listen((_) {
      _lastRefresh.clear();
      unawaited(_refreshStale());
    });
  }
  final AppCache cache;
  final ConnectivityCubit connectivity;
  final String? Function() userId;
  final updates = StreamController<String>.broadcast();
  final Set<String> _staleKinds = {};
  bool get stale => _staleKinds.isNotEmpty;
  StreamSubscription<Reachability>? _connection;
  String? _lastUser;

  /// Pending fetches keyed by account and data kind.
  final Map<String, Future<Object>> _refreshing = {};

  /// Fetch callbacks used after reconnection.
  final Map<String, Future<Object> Function()> _refreshers = {};
  final Map<String, DateTime> _lastRefresh = {};

  bool get online => connectivity.state == Reachability.online;
  Future<String> owner() async {
    final id = userId();
    if (id == null) throw StateError('Please sign in again.');
    if (_lastUser != null && _lastUser != id) await clear();
    await cache.ensureUser(id);
    _lastUser = id;
    return id;
  }

  Future<List<T>> list<T>(
    String kind,
    Future<List<T>> Function() remote,
    T Function(Map<String, dynamic>) decode,
    Map<String, dynamic> Function(T) encode,
  ) async {
    final id = await owner();
    final key = '$id/$kind';
    final saved = (await cache.read(kind, id)).map(decode).toList();
    final hasSaved = await cache.hasSnapshot(kind, id);
    Future<List<T>> fetch() async {
      try {
        final fresh = await remote();
        if (userId() == id) {
          await cache.replace(kind, id, fresh.map(encode).toList());
          _staleKinds.remove(kind);
          _lastRefresh[kind] = DateTime.now();
          updates.add(kind);
        }
        return fresh;
      } catch (_) {
        if (userId() == id) {
          _staleKinds.add(kind);
          updates.add('stale');
        }
        rethrow;
      }
    }

    // Reuse the pending fetch for concurrent readers.
    Future<List<T>> refresh() async {
      final pending = _refreshing[key] ??= fetch().whenComplete(() {
        _refreshing.remove(key);
      });
      return await pending as List<T>;
    }

    _refreshers[kind] = refresh;

    if (!online) {
      _staleKinds.add(kind);
      if (hasSaved) return saved;
      throw const NeedsInternetException();
    }
    if (hasSaved) {
      if (_lastRefresh[kind] == null || DateTime.now().difference(_lastRefresh[kind]!).inSeconds >= 3) {
        unawaited(refresh().catchError((Object _) => saved));
      }
      return saved;
    }
    return refresh();
  }

  /// Refreshes data shown offline, even when the screen that read it has closed.
  /// The banner clears only after a successful fetch.
  Future<void> _refreshStale() async {
    for (final kind in _staleKinds.toList()) {
      try {
        await _refreshers[kind]?.call();
      } catch (_) {
        // The kind stays stale and is retried on the next reconnection.
      }
    }
  }

  void requireOnline() {
    if (!online) throw const OfflineActionException();
  }

  void markStale(String kind) {
    _staleKinds.add(kind);
    updates.add('stale');
  }

  void requireAvailability() {
    if (!online) throw const NeedsInternetException();
  }

  Future<void> clear() async {
    _lastUser = null;
    _staleKinds.clear();
    _lastRefresh.clear();
    _refreshers.clear();
    await cache.clear();
  }

  Future<void> close() async {
    await _connection?.cancel();
    await updates.close();
  }

  Stream<List<T>> watch<T>(
    String kind,
    Future<List<T>> Function() read,
    Stream<List<T>> Function() remoteWatch,
    Map<String, dynamic> Function(T) encode,
  ) {
    late StreamController<List<T>> controller;
    StreamSubscription<String>? updatesSub;
    StreamSubscription<Reachability>? connectivitySub;
    StreamSubscription<List<T>>? remoteSub;
    Future<void> startRemote() async {
      await remoteSub?.cancel();
      remoteSub = null;
      if (!online || userId() == null) return;
      final watchedUser = await owner();
      remoteSub = remoteWatch().listen(
        (items) async {
          if (userId() != watchedUser) return;
          await cache.replace(kind, watchedUser, items.map(encode).toList());
          if (_staleKinds.remove(kind)) updates.add('fresh');
          if (!controller.isClosed) controller.add(items);
        },
        onError: (Object _) {
          _staleKinds.add(kind);
          updates.add('stale');
        },
      );
    }

    controller = StreamController<List<T>>(
      onListen: () {
        read()
            .then((items) {
              if (!controller.isClosed) controller.add(items);
            })
            .catchError((Object e, StackTrace s) {
              if (!controller.isClosed) controller.addError(e, s);
            });
        updatesSub = updates.stream.where((value) => value == kind).listen((_) {
          read().then((items) {
            if (!controller.isClosed) controller.add(items);
          });
        });
        connectivitySub = connectivity.stream.listen((_) => startRemote());
        startRemote();
      },
      onCancel: () async {
        await updatesSub?.cancel();
        await connectivitySub?.cancel();
        await remoteSub?.cancel();
      },
    );
    return controller.stream;
  }
}
