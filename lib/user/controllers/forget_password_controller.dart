// forget_password_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/services/localization/stringextensions.dart';

class ForgetPasswordController with ChangeNotifier {
  // 1. STATE
  final emailController = TextEditingController();
  bool _isSending = false;

  // 2. GETTERS
  bool get isSending => _isSending;

  // 3. LOGIC GỬI EMAIL
  Future<void> sendResetEmail(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final email = emailController.text.trim();

    // Validate Email
    if (email.isEmpty || !RegExp(r'\S+@\S+\.\S+').hasMatch(email)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('pleaseEnterValidEmail'.tr(context)),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return;
    }

    // Bắt đầu gửi
    _isSending = true;
    notifyListeners();

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('passwordResetEmailSent'.tr(context)),
            backgroundColor: Colors.green,
          ),
        );

        // Đợi 2 giây rồi đóng màn hình
        await Future.delayed(const Duration(seconds: 2));
        if (context.mounted && Navigator.canPop(context)) {
          Navigator.pop(context);
        }
      }
    } on FirebaseAuthException catch (e) {
      String message = 'errorSendingEmail'.tr(context) + (e.message ?? "");
      if (e.code == 'user-not-found') {
        message = 'errorUserNotFound'.tr(context);
      }
      print('Lỗi gửi email reset: ${e.code}');

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
        );
      }
    } catch (e) {
      print('Lỗi không xác định khi gửi email: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('errorUnknown'.tr(context)),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }
}