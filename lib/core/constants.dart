// environment config values
class ApiConfig {
  // no instances
  const ApiConfig._();

  // api url from build flag
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:3000/api/v1',
  );

  // set request timeouts
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 20);
}

// sync engine storage keys
class SyncKeys {
  const SyncKeys._();

  // last sync time key
  static const String lastSyncAt = 'lastSyncAt';
}
