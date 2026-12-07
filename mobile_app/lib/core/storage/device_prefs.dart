import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Small choices kept on this device only (hidden jobs, the weekly goal).
/// They never go to the server. Failures are ignored: the choice then lasts
/// until the app closes.
abstract interface class DevicePrefs {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class SecureDevicePrefs implements DevicePrefs {
  const SecureDevicePrefs([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;
  static const _prefix = 'sharkhire.';

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: '$_prefix$key');
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: '$_prefix$key', value: value);
    } catch (_) {}
  }
}

/// Keeps values in memory (tests, or where storage isn't available).
class MemoryDevicePrefs implements DevicePrefs {
  final _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;
}

final devicePrefsProvider = Provider<DevicePrefs>(
  (ref) => const SecureDevicePrefs(),
);
