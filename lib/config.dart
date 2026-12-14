import 'package:flutter/foundation.dart';

/// Application-level configuration.
///
/// Base URL selection by target:
///   Android emulator  → http://10.0.2.2/api/v1  (Laravel Sail on port 80)
///   Web / Desktop / iOS → http://localhost/api/v1
///   Physical device   → http://192.168.x.x/api/v1
///   Production        → https://api.campusconnect.edu/api/v1
///
/// Override at run time (no code change needed):
///   flutter run --dart-define=BASE_URL=http://192.168.1.100/api/v1
///   or
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.100/api
///
/// WSL2 note: Docker / Laravel Sail inside WSL2 maps port 80 to Windows.
/// From an Android emulator, use 10.0.2.2; from Windows/Web/iOS, use localhost.
class AppConfig {
  AppConfig._(); // prevent instantiation

  static const String _envBaseUrl = String.fromEnvironment('BASE_URL');
  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (_envApiBaseUrl.isNotEmpty) {
      final clean = _envApiBaseUrl.endsWith('/')
          ? _envApiBaseUrl.substring(0, _envApiBaseUrl.length - 1)
          : _envApiBaseUrl;
      return clean.endsWith('/v1') ? clean : '$clean/v1';
    }
    return (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
        ? 'http://10.0.2.2/api/v1'
        : 'http://localhost/api/v1';
  }
}
