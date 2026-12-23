import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../controllers/auth_controller.dart';
import '../controllers/kegiatan_controller.dart';
import '../controllers/laporan_controller.dart';
import '../controllers/settings_controller.dart';
import '../controllers/shell_controller.dart';
import '../data/kegiatan_repository.dart';
import '../pages/form_kegiatan_page.dart';
import '../pages/login_page.dart';
import '../pages/register_page.dart';
import '../pages/shell_page.dart';
import '../pages/status_server_page.dart';
import '../services/api_client.dart';
import '../services/auth_api.dart';
import '../services/kegiatan_api.dart';
import '../services/laporan_api.dart';
import '../services/token_storage.dart';
import 'app_routes.dart';

/// Mendaftarkan seluruh service global & controller inti ke container GetX.
/// Parameter opsional memudahkan injeksi mock pada pengujian unit & widget.
Future<AuthController> inisialisasiDependensi({
  TokenStorage? tokenStorage,
  http.Client? rawHttpClient,
  KegiatanRepository? repositoryOverride,
  bool muatPreferensi = true,
}) async {
  final settings = Get.put(SettingsController(), permanent: true);
  if (muatPreferensi) {
    await settings.muat();
  }

  final storage = tokenStorage ?? SecureTokenStorage();
  final auth = Get.put(AuthController(storage: storage), permanent: true);

  final apiClient = Get.put<http.Client>(
    ApiClient(
      inner: rawHttpClient,
      tokenReader: () => auth.accessToken,
      onUnauthorized: auth.handleSessionExpired,
    ),
    permanent: true,
  );

  final authApi = Get.put(
    AuthApi(
      client: apiClient,
      baseUrlReader: () => settings.apiUrl.value,
    ),
    permanent: true,
  );
  auth.authApi = authApi;

  final repository = repositoryOverride ??
      ApiKegiatanRepository(
        kegiatanApi: KegiatanApi(
          client: apiClient,
          baseUrlReader: () => settings.apiUrl.value,
        ),
        laporanApi: LaporanApi(
          client: apiClient,
          baseUrlReader: () => settings.apiUrl.value,
        ),
      );
  Get.put<KegiatanRepository>(repository, permanent: true);

  await auth.restoreSession();
  return auth;
}

/// Binding halaman utama setelah pengguna berhasil login.
class HomeBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<KegiatanRepository>();
    Get.lazyPut<ShellController>(() => ShellController(), fenix: true);
    Get.lazyPut<KegiatanController>(
      () => KegiatanController(repository: repo),
      fenix: true,
    );
    Get.lazyPut<LaporanController>(
      () => LaporanController(repository: repo),
      fenix: true,
    );
  }
}

/// Daftar seluruh halaman aplikasi pada sistem routing GetX (`GetMaterialApp`).
abstract class AppPages {
  static final pages = <GetPage<dynamic>>[
    GetPage(
      name: Routes.login,
      page: () => const LoginPage(),
    ),
    GetPage(
      name: Routes.register,
      page: () => const RegisterPage(),
    ),
    GetPage(
      name: Routes.home,
      page: () => const ShellPage(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: Routes.formKegiatan,
      page: () => const FormKegiatanPage(),
    ),
    GetPage(
      name: Routes.statusServer,
      page: () => const StatusServerPage(),
    ),
  ];
}
