import 'dart:async';

import 'package:http/http.dart' as http;

import 'api_exception.dart';

/// Pembungkus [http.Client] (pola Decorator) yang:
/// 1. Menyisipkan header `Authorization: Bearer <token>` secara otomatis.
/// 2. Menangkap galat tanpa koneksi / timeout menjadi [ApiException].
/// 3. Mendeteksi respons `401 Unauthorized` pada endpoint terproteksi
///    dan memicu callback [onUnauthorized] (auto-logout sesi kedaluwarsa).
class ApiClient extends http.BaseClient {
  final http.Client _inner;
  final String? Function() _tokenReader;
  final FutureOr<void> Function()? _onUnauthorized;

  ApiClient({
    http.Client? inner,
    required String? Function() tokenReader,
    FutureOr<void> Function()? onUnauthorized,
  })  : _inner = inner ?? http.Client(),
        _tokenReader = tokenReader,
        _onUnauthorized = onUnauthorized;

  bool _isEndpointPublikAuth(Uri url) {
    final path = url.path;
    return path.endsWith('/auth/login') || path.endsWith('/auth/register');
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (!request.headers.containsKey('Authorization') &&
        !_isEndpointPublikAuth(request.url)) {
      final token = _tokenReader();
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
    }

    try {
      final response = await _inner.send(request);
      if (response.statusCode == 401 && !_isEndpointPublikAuth(request.url)) {
        await _onUnauthorized?.call();
      }
      return response;
    } catch (e) {
      throw ApiException.dariError(e);
    }
  }

  @override
  void close() => _inner.close();
}
