// options_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:hypergram/launcher/views/launcher_view.dart';
import '/services/theme/themeprovider.dart';
import '/user/views/login_view.dart';
import '/user/views/register_view.dart';
import '/options/models/options_model.dart';
import '/about/views/about_view.dart';
import '/help/views/help_view.dart';
import '/contact/views/contact_view.dart';

class OptionsController {

  // 1. AUTH STREAM
  Stream<User?> get authStateChanges => FirebaseAuth.instance.authStateChanges();

  // 2. LOGIC ĐĂNG XUẤT
  Future<void> signOut(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();
      print("Người dùng đã đăng xuất!");
      // Quay về màn hình đầu tiên (thường là Launcher/Welcome)
      if (context.mounted) {
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    } catch (e) {
      print("Lỗi đăng xuất: $e");
      // Bạn có thể throw lỗi để View xử lý hiển thị Snackbar
      rethrow;
    }
  }

  // 3. LOGIC ĐỔI NGÔN NGỮ
  void changeLanguage(BuildContext context, String langCode) {
    LauncherApp.setLocale(context, Locale(langCode));
  }

  // 4. LOGIC ĐỔI THEME
  void changeTheme(BuildContext context, ThemeMode mode) {
    // Sử dụng Provider.of với listen: false để gọi hàm
    Provider.of<ThemeProvider>(context, listen: false).setThemeMode(mode);
  }

  // 5. ĐIỀU HƯỚNG
  void navigateToLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const Login()),
    );
  }

  void navigateToRegister(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const Register()),
    );
  }

  void navigateToHelp(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const HelpView()),
    );
  }

  void navigateToAbout(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AboutView()),
    );
  }

  void navigateToContact(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ContactView()),
    );
  }

  // 6. HELPERS
  bool isLanguageSupported(String langCode) {
    return OptionsModel.supportedLanguages.contains(langCode);
  }
}