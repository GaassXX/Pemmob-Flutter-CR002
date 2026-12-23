import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraksi penyimpanan token JWT agar mudah diuji (unit/widget test)
/// tanpa memerlukan plugin native.
abstract class TokenStorage {
  Future<String?> baca(String kunci);
  Future<void> tulis(String kunci, String nilai);
  Future<void> hapusSemua();
}

/// Penyimpanan terenkripsi menggunakan Keystore (Android) dan Keychain (iOS),
/// dilengkapi fallback memori bila platform desktop tidak memiliki keyring.
class SecureTokenStorage implements TokenStorage {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final Map<String, String> _fallback = {};

  @override
  Future<String?> baca(String kunci) async {
    try {
      return await _storage.read(key: kunci);
    } on MissingPluginException {
      return _fallback[kunci];
    } on PlatformException {
      return _fallback[kunci];
    }
  }

  @override
  Future<void> tulis(String kunci, String nilai) async {
    try {
      await _storage.write(key: kunci, value: nilai);
    } on MissingPluginException {
      _fallback[kunci] = nilai;
    } on PlatformException {
      _fallback[kunci] = nilai;
    }
  }

  @override
  Future<void> hapusSemua() async {
    _fallback.clear();
    try {
      await _storage.deleteAll();
    } on MissingPluginException {
      // Abaikan pada lingkungan tanpa plugin native.
    } on PlatformException {
      // Abaikan bila keyring sistem tidak tersedia.
    }
  }
}

/// Penyimpanan berbasis memori untuk pengujian otomatis.
class MemoryTokenStorage implements TokenStorage {
  final Map<String, String> _data = {};

  @override
  Future<String?> baca(String kunci) async => _data[kunci];

  @override
  Future<void> tulis(String kunci, String nilai) async {
    _data[kunci] = nilai;
  }

  @override
  Future<void> hapusSemua() async {
    _data.clear();
  }
}
