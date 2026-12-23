import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'controllers/auth_controller.dart';
import 'controllers/settings_controller.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await inisialisasiDependensi();
  runApp(const TabungKuApp());
}

ThemeData buatTema(Color seed, Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: brightness,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor:
        brightness == Brightness.light ? const Color(0xFFF8FAFC) : null,
    appBarTheme: const AppBarTheme(centerTitle: true),
  );
}

class TabungKuApp extends StatelessWidget {
  const TabungKuApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsController>();
    final auth = Get.find<AuthController>();

    return Obx(
      () => GetMaterialApp(
        title: 'TabungKu Mobile',
        debugShowCheckedModeBanner: false,
        theme: buatTema(settings.seedColor.value, Brightness.light),
        darkTheme: buatTema(settings.seedColor.value, Brightness.dark),
        themeMode: settings.themeMode.value,
        initialRoute: auth.isLoggedIn ? Routes.home : Routes.login,
        getPages: AppPages.pages,
      ),
    );
  }
}
