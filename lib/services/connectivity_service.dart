import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Service to monitor network connectivity status
class ConnectivityService {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  final Connectivity _connectivity = Connectivity();
  StreamController<bool>? _connectivityController;
  StreamSubscription? _subscription;

  /// Stream of connectivity changes (true = online, false = offline)
  Stream<bool> get connectivityStream {
    _connectivityController ??= StreamController<bool>.broadcast(
      onListen: _startListening,
      onCancel: _stopListening,
    );
    return _connectivityController!.stream;
  }

  void _startListening() {
    _subscription = _connectivity.onConnectivityChanged.listen((dynamic result) {
      bool isOnline;
      if (result is List) {
        isOnline = result.any((r) => r != ConnectivityResult.none);
      } else {
        isOnline = (result as ConnectivityResult) != ConnectivityResult.none;
      }
      _connectivityController?.add(isOnline);
    });
  }

  void _stopListening() {
    _subscription?.cancel();
    _subscription = null;
  }

  /// Check if device is currently online
  Future<bool> isOnline() async {
    try {
      final dynamic result = await _connectivity.checkConnectivity();
      if (result is List) {
        return result.any((r) => r != ConnectivityResult.none);
      } else {
        return (result as ConnectivityResult) != ConnectivityResult.none;
      }
    } catch (e) {
      // If we can't check connectivity, assume offline
      return false;
    }
  }

  void dispose() {
    _subscription?.cancel();
    _connectivityController?.close();
    _connectivityController = null;
  }
}
