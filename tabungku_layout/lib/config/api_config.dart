import 'package:flutter/foundation.dart';

/// Base URL API yang disuntikkan melalui `--dart-define=API_URL=...`.
const _envApiUrl = String.fromEnvironment('API_URL', defaultValue: '');

/// Menentukan alamat bawaan backend TabungKu Cloud sesuai platform:
/// - Android Emulator : `http://10.0.2.2:8000`
/// - Web / Desktop / iOS Simulator : `http://localhost:8000`
String get apiUrlBawaan {
  if (_envApiUrl.isNotEmpty) {
    return _envApiUrl.trim().replaceAll(RegExp(r'/+$'), '');
  }
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8000';
  }
  return 'http://localhost:8000';
}

/// Batas waktu tunggu setiap permintaan HTTP ke server.
const batasWaktu = Duration(seconds: 10);
