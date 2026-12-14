/// Values that change between an emulator, a real phone and the deployed API.
class ApiConfig {
  // no instances
  const ApiConfig._();

  /// Passed in at build time, for example:
  ///   `flutter run --dart-define=API_URL=http://10.0.2.2:3000/api/v1`
  ///
  /// 10.0.2.2 is how the Android emulator reaches "localhost" on your computer.
  /// On a real phone use your laptop's Wi-Fi address, and on Render the
  /// `https://<service>.onrender.com/api/v1` URL.
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:3000/api/v1',
  );

  /// A sleeping free-tier server needs a few seconds to wake up, so these are
  /// generous compared with the defaults.
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 20);
}

/// Keys used by the sync engine inside the local database.
class SyncKeys {
  const SyncKeys._();

  // last sync time key
  static const String lastSyncAt = 'lastSyncAt';
}
