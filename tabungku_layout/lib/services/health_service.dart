import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../controllers/settings_controller.dart';
import 'api_exception.dart';

class StatusServer {
  final bool apiOk;
  final bool databaseOk;
  final String waktuServer;
  final String? versiMysql;
  final String? detail;
  final Duration latensi;

  const StatusServer({
    required this.apiOk,
    required this.databaseOk,
    required this.waktuServer,
    required this.latensi,
    this.versiMysql,
    this.detail,
  });
}

/// Memanggil `GET /health` dan mengukur latensi koneksi ke server & database.
Future<StatusServer> cekServer({
  http.Client? client,
  String? baseUrlOverride,
}) async {
  final c = client ?? http.Client();
  final url = baseUrlOverride ??
      (Get.isRegistered<SettingsController>()
          ? Get.find<SettingsController>().apiUrl.value
          : apiUrlBawaan);
  final jam = Stopwatch()..start();
  try {
    final res = await c.get(Uri.parse('$url/health')).timeout(batasWaktu);
    jam.stop();
    if (res.statusCode != 200 && res.statusCode != 503) {
      throw ApiException.dariRespons(res);
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return StatusServer(
      apiOk: true,
      databaseOk: data['database'] == 'ok',
      waktuServer: (data['waktu_server'] as String?) ?? '-',
      versiMysql: data['mysql_version'] as String?,
      detail: data['detail'] as String?,
      latensi: jam.elapsed,
    );
  } catch (e) {
    throw ApiException.dariError(e);
  } finally {
    if (client == null) c.close();
  }
}
