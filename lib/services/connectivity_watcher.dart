import 'package:connectivity_plus/connectivity_plus.dart';

// check and watch network state
class ConnectivityWatcher {
  // constructor with optional connectivity
  ConnectivityWatcher({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  // stream of online changes
  Stream<bool> get onStatusChange =>
      _connectivity.onConnectivityChanged.map(_hasNetwork).distinct();

  // check network right now
  Future<bool> isOnline() async => _hasNetwork(await _connectivity.checkConnectivity());

  // any non-none connection
  static bool _hasNetwork(List<ConnectivityResult> results) =>
      results.any((ConnectivityResult result) => result != ConnectivityResult.none);
}
