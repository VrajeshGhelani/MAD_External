import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  final Connectivity _connectivity = Connectivity();

  /// Returns true if the device has an active internet connection.
  Future<bool> isOnline() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return _isConnected(results);
    } catch (_) {
      return false; // Safely fall back to offline if exception occurs
    }
  }

  /// Listens to network transitions and emits true if Online, false if Offline.
  Stream<bool> get onConnectivityChanged {
    return _connectivity.onConnectivityChanged.map((results) => _isConnected(results));
  }

  bool _isConnected(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    // Check if any active connectivity has internet path capabilities
    return results.any((result) =>
        result == ConnectivityResult.wifi ||
        result == ConnectivityResult.mobile ||
        result == ConnectivityResult.ethernet ||
        result == ConnectivityResult.vpn);
  }
}
