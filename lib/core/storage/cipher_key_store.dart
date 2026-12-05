import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the Hive encryption key lives. Behind an interface so the
/// migration can be tested without the platform keystore.
abstract interface class CipherKeyStore {
  /// The saved 32-byte key, or null if none was ever saved (or the
  /// keystore lost it).
  Future<List<int>?> read();

  Future<void> write(List<int> key);
}

/// Android Keystore / iOS Keychain via `flutter_secure_storage`.
///
/// The key is wrapped by a hardware-backed key that never leaves the
/// device and is excluded from backups, so a copied Hive file is useless on
/// its own.
class SecureCipherKeyStore implements CipherKeyStore {
  SecureCipherKeyStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _name = 'hive_cipher_key_v1';

  @override
  Future<List<int>?> read() async {
    final raw = await _storage.read(key: _name);
    if (raw == null) return null;
    try {
      final key = base64Decode(raw);
      return key.length == 32 ? key : null;
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> write(List<int> key) =>
      _storage.write(key: _name, value: base64Encode(key));
}

/// In memory, for tests and for the demo build (whose cache is throwaway).
class MemoryCipherKeyStore implements CipherKeyStore {
  MemoryCipherKeyStore([this.key]);

  List<int>? key;

  @override
  Future<List<int>?> read() async => key;

  @override
  Future<void> write(List<int> key) async => this.key = key;
}
