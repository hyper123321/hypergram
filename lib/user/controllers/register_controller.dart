// register_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hypergram/glassnavbar/views/main_nav_view.dart';
import '/user/views/login_view.dart';
import '/services/localization/stringextensions.dart';
import '/services/utils/toastutil.dart';

// --- HÀM HELPER ĐIỀU HƯỚNG (GIỮ NGUYÊN) ---
Route _createNoAnimationReplacementRoute(Widget page) {
  return PageRouteBuilder(
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
  );
}

class RegisterController with ChangeNotifier {
  // 1. STATE
  bool _isLoading = false;
  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  // 2. GETTERS
  bool get isLoading => _isLoading;

  // 3. VALIDATION LOGIC
  String? validateEmail(BuildContext context, String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'pleaseEnterEmail'.tr(context);
    }
    if (!RegExp(r'\S+@\S+\.\S+').hasMatch(value)) {
      return 'errorInvalidEmail'.tr(context);
    }
    return null;
  }

  String? validatePassword(BuildContext context, String? value) {
    if (value == null || value.isEmpty) {
      return 'pleaseEnterPassword'.tr(context);
    }
    if (value.length < 6) {
      return 'errorWeakPassword'.tr(context);
    }
    return null;
  }

  String? validateConfirmPassword(BuildContext context, String? value) {
    if (value == null || value.isEmpty) {
      return 'pleaseConfirmPassword'.tr(context);
    }
    if (value != passwordController.text) {
      return 'errorPasswordMismatch'.tr(context);
    }
    return null;
  }

  // 4. LOGIC ĐĂNG KÝ
  Future<void> signUp(BuildContext context) async {
    FocusScope.of(context).unfocus();
    if (!formKey.currentState!.validate()) {
      return;
    }

    if (passwordController.text != confirmPasswordController.text) {
      ToastUtil.showErrorToast('errorPasswordMismatch'.tr(context));
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      // 1. Tạo tài khoản Auth
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );
      print('Đăng ký Auth thành công: ${userCredential.user?.email}');

      // 2. Tạo Profile trên Firestore
      if (userCredential.user != null) {
        String defaultUsername = userCredential.user!.email!.split('@')[0];
        Map<String, dynamic> userData = {
          'uid': userCredential.user!.uid,
          'email': userCredential.user!.email,
          'displayName': defaultUsername,
          'bio': '',
          'createdAt': FieldValue.serverTimestamp(),
          'friends': [],
          'birthDate': null,
          'gender': null,
          'address': null,
          'avatarUrl': null,
          'followerCount': 0,
          'totalLikes': 0,
          'accountType': 'public',
          'followers': [],
        };
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userCredential.user!.uid)
            .set(userData);
        print('Tạo dữ liệu Firestore thành công!');
      }

      if (context.mounted) {
        ToastUtil.showToast('registerSuccess'.tr(context));

        // 3. Điều hướng vào App chính
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const MainTabs()),
              (Route<dynamic> route) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      String message;
      if (e.code == 'weak-password') {
        message = 'errorWeakPassword'.tr(context);
      } else if (e.code == 'email-already-in-use') {
        message = 'errorEmailInUse'.tr(context);
      } else if (e.code == 'invalid-email') {
        message = 'errorInvalidEmail'.tr(context);
      } else {
        message = 'loginFailed'.tr(context);
      }
      print('Lỗi đăng ký Auth: ${e.code}');
      if (context.mounted) {
        ToastUtil.showErrorToast(message);
      }
    } catch (e) {
      print('Lỗi không xác định: $e');
      if (context.mounted) {
        ToastUtil.showErrorToast('errorUnknown'.tr(context));
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // 5. ĐIỀU HƯỚNG
  void navigateToLogin(BuildContext context) {
    Navigator.pushReplacement(
        context, _createNoAnimationReplacementRoute(const Login()));
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }
}