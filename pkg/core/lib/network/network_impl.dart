import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:core/core.dart';

/// Network connection implementation
final class NetworkImpl implements NetworkBase {
  /// Constructor
  new({required this._connectivity})
    : _connectionStatusController =
          StreamController<NetworkStatus>.broadcast() {
    _initConnectivity();

    _subscription = _connectivity.onConnectivityChanged.listen(
      (results) => _publish(_statusFromResults(results)),
    );
  }

  // Fields
  late final StreamSubscription<List<ConnectivityResult>> _subscription;
  final StreamController<NetworkStatus> _connectionStatusController;
  final Connectivity _connectivity;

  // Callback collections
  final Set<VoidCallback> _onlineCallbacks = {};
  final Set<VoidCallback> _offlineCallbacks = {};

  bool? _online;

  Future<void> _initConnectivity() async {
    try {
      _publish(_statusFromResults(await _connectivity.checkConnectivity()));
    } on Exception catch (e) {
      debugPrint('Error checking initial connectivity: $e');
      _publish(NetworkStatus.offline);
    }
  }

  NetworkStatus _statusFromResults(List<ConnectivityResult> results) {
    final connected = results.firstWhereOrNull(
      (result) => result != ConnectivityResult.none,
    );
    return connected == null
        ? NetworkStatus.offline
        : getStatusFromResult(connected);
  }

  void _publish(NetworkStatus status) {
    if (_connectionStatusController.isClosed) {
      return;
    }
    _connectionStatusController.add(status);
    final online = status != NetworkStatus.offline;
    final previous = _online;
    _online = online;
    if (previous == online) {
      return;
    }
    final callbacks = online ? _onlineCallbacks : _offlineCallbacks;
    for (final callback in Set<VoidCallback>.of(callbacks)) {
      if (callbacks.contains(callback)) {
        callback();
      }
    }
  }

  @override
  Future<bool> get isConnected async {
    try {
      final connectivityResults = await _connectivity.checkConnectivity();
      // Empty list: treat as unknown, not offline — `.any` on [] is false and
      // caused false [NoNetworkException] while the user was connected.
      if (connectivityResults.isEmpty) {
        return true;
      }
      final status = _statusFromResults(connectivityResults);
      _publish(status);
      return status != NetworkStatus.offline;
    } on Exception catch (e) {
      debugPrint('Error checking connectivity: $e');
      return false;
    }
  }

  // Convert from the third part enum to our own enum
  @visibleForTesting
  NetworkStatus getStatusFromResult(ConnectivityResult result) {
    return switch (result) {
      ConnectivityResult.mobile => NetworkStatus.cellular,
      ConnectivityResult.wifi => NetworkStatus.wifi,
      ConnectivityResult.none => NetworkStatus.offline,
      ConnectivityResult.bluetooth ||
      ConnectivityResult.ethernet ||
      ConnectivityResult.vpn ||
      ConnectivityResult.satellite ||
      ConnectivityResult.other => NetworkStatus.other,
    };
  }

  @override
  void addListener({VoidCallback? onOnline, VoidCallback? onOffline}) {
    assert(
      onOnline != null || onOffline != null,
      'At least one of onOnline or onOffline must be provided',
    );

    if (onOnline != null) _onlineCallbacks.add(onOnline);
    if (onOffline != null) _offlineCallbacks.add(onOffline);
  }

  @override
  void removeListener({VoidCallback? onOnline, VoidCallback? onOffline}) {
    if (onOnline != null) _onlineCallbacks.remove(onOnline);
    if (onOffline != null) _offlineCallbacks.remove(onOffline);
  }

  // Remove all listeners
  @visibleForTesting
  void clearStatusChangeListeners() {
    _onlineCallbacks.clear();
    _offlineCallbacks.clear();
  }

  @override
  void dispose() {
    // Clean up all status listeners
    clearStatusChangeListeners();

    // Clean up main controller and subscription
    _connectionStatusController.close();
    _subscription.cancel();
  }

  @override
  Stream<NetworkStatus> get connectionStatusStream =>
      _connectionStatusController.stream;
}
