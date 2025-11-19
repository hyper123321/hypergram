// welcome_controller.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hypergram/launcher/views/launcher_view.dart';
import 'package:hypergram/glassnavbar/views/main_nav_view.dart';
import '/launcher/models/welcome_model.dart';

class WelcomeController with ChangeNotifier {
  // 1. Quản lý PageView
  final PageController pageController = PageController();

  // 2. Quản lý trạng thái (State)
  String _selectedLanguageCode = 'system';
  String get selectedLanguageCode => _selectedLanguageCode;

  // --- LOGIC NGHIỆP VỤ (BUSINESS LOGIC) ---

  // Được gọi khi nhấn nút "Next" ở màn hình chào mừng
  void navigateToNextPage() {
    pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  // --- THÊM PHƯƠNG THỨC NÀY ---
  // Được gọi khi nhấn nút "Back" ở màn hình chọn ngôn ngữ
  void navigateToPreviousPage() {
    pageController.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }
  // --- KẾT THÚC THÊM ---

  // Được gọi khi nhấn chọn 1 ngôn ngữ
  void onLanguageSelected(BuildContext context, String langCode) {
    _selectedLanguageCode = langCode;
    notifyListeners(); // Thông báo cho View vẽ lại (cập nhật dấu check)

    if (langCode == 'system') {
      LauncherApp.setLocale(context, null);
    } else {
      LauncherApp.setLocale(context, Locale(langCode));
    }
  }

  // Được gọi khi nhấn "Tiếp tục" ở màn hình chọn ngôn ngữ (bước cuối)
  Future<void> onContinuePressed(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();

    if (_selectedLanguageCode != 'system') {
      await prefs.setString(LOCALE_KEY, _selectedLanguageCode);
      if (context.mounted) {
        LauncherApp.setLocale(context, Locale(_selectedLanguageCode));
      }
    } else {
      await prefs.remove(LOCALE_KEY);
      if (context.mounted) {
        LauncherApp.setLocale(context, null);
      }
    }

    await prefs.setBool(ONBOARDING_KEY, true);

    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainTabs()),
      );
    }
  }

  // Đừng quên dispose controller
  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }
}