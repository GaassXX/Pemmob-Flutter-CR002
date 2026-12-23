import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

/// Controller GetX untuk mengelola preferensi aplikasi (Tema, Target Tabungan, Base URL API).
class SettingsController extends GetxController {
  static const pilihanWarna = <Color>[
    Color(0xFF1E3A8A), // Modern Navy Fintech (warna utama TabungKu)
    Colors.teal,
    Colors.indigo,
    Colors.deepOrange,
  ];

  final Rx<ThemeMode> themeMode = ThemeMode.light.obs;
  final Rx<Color> seedColor = pilihanWarna.first.obs;
  final RxInt targetHarian = 50000.obs;
  final RxString apiUrl = apiUrlBawaan.obs;

  Future<void> muat() async {
    final prefs = await SharedPreferences.getInstance();
    final gelap = prefs.getBool('gelap') ?? false;
    final indexWarna = (prefs.getInt('warna') ?? 0)
        .clamp(0, pilihanWarna.length - 1)
        .toInt();

    themeMode.value = gelap ? ThemeMode.dark : ThemeMode.light;
    seedColor.value = pilihanWarna[indexWarna];
    targetHarian.value = prefs.getInt('target') ?? 50000;

    final tersimpanUrl = prefs.getString('api_url');
    if (tersimpanUrl != null && tersimpanUrl.trim().isNotEmpty) {
      apiUrl.value = tersimpanUrl.trim().replaceAll(RegExp(r'/+$'), '');
    } else {
      apiUrl.value = apiUrlBawaan;
    }
  }

  Future<void> simpanGelap(bool gelap) async {
    themeMode.value = gelap ? ThemeMode.dark : ThemeMode.light;
    Get.changeThemeMode(themeMode.value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('gelap', gelap);
  }

  Future<void> simpanWarna(int index) async {
    final aman = index.clamp(0, pilihanWarna.length - 1).toInt();
    seedColor.value = pilihanWarna[aman];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('warna', aman);
  }

  Future<void> simpanTargetLokal(int nilai) async {
    targetHarian.value = nilai;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('target', nilai);
  }

  Future<void> simpanApiUrl(String nilai) async {
    final bersih = nilai.trim().replaceAll(RegExp(r'/+$'), '');
    apiUrl.value = bersih.isEmpty ? apiUrlBawaan : bersih;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_url', apiUrl.value);
  }
}
