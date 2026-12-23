import 'package:get/get.dart';

/// Controller GetX untuk mengelola indeks tab aktif pada [ShellPage].
class ShellController extends GetxController {
  final RxInt tabIndex = 0.obs;

  void pilihTab(int index) {
    tabIndex.value = index;
  }
}
