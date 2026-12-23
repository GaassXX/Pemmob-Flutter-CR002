import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../controllers/settings_controller.dart';
import '../models/kegiatan.dart';
import '../utils/format.dart';
import 'api_exception.dart';

/// Klien HTTP untuk endpoint agregasi `/laporan/harian` dan `/laporan/rentang`.
class LaporanApi {
  final http.Client _client;
  final String Function() _baseUrl;

  LaporanApi({
    http.Client? client,
    String Function()? baseUrlReader,
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrlReader ??
            (() => Get.isRegistered<SettingsController>()
                ? Get.find<SettingsController>().apiUrl.value
                : apiUrlBawaan);

  Future<dynamic> _get(String path, Map<String, String> query) async {
    try {
      final uri =
          Uri.parse('${_baseUrl()}$path').replace(queryParameters: query);
      final res = await _client.get(uri).timeout(batasWaktu);
      if (res.statusCode != 200) {
        throw ApiException.dariRespons(res);
      }
      return jsonDecode(res.body);
    } catch (e) {
      throw ApiException.dariError(e);
    }
  }

  Future<LaporanHarian> harian(String tanggal) async {
    final j = await _get('/laporan/harian', {'tanggal': tanggal});
    return LaporanHarian.fromJson(j as Map<String, dynamic>);
  }

  Future<List<MapEntry<DateTime, Ringkasan>>> rentang(
    DateTime mulai,
    DateTime sampai,
  ) async {
    final j = await _get('/laporan/rentang', {
      'mulai': fmtTanggal(mulai),
      'sampai': fmtTanggal(sampai),
    });
    return [
      for (final e in j as List<dynamic>)
        MapEntry(
          DateTime.parse((e as Map<String, dynamic>)['tanggal'] as String),
          Ringkasan.fromJson(e),
        ),
    ];
  }
}
