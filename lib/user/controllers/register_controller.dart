// user/controllers/register_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:hypergram/glassnavbar/views/main_nav_view.dart';
import '../views/save_account_view.dart';
import '/user/views/login_view.dart';
import '/services/localization/stringextensions.dart';
import '/services/utils/toastutil.dart';

Route _createNoAnimationReplacementRoute(Widget page) {
  return PageRouteBuilder(
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
  );
}

class RegisterController with ChangeNotifier {
  bool _isLoading = false;
  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool get isLoading => _isLoading;

  String? validateEmail(BuildContext context, String? value) {
    if (value == null || value.trim().isEmpty) return 'pleaseEnterEmail'.tr(context);
    if (!RegExp(r'\S+@\S+\.\S+').hasMatch(value)) return 'errorInvalidEmail'.tr(context);
    return null;
  }
  String? validatePassword(BuildContext context, String? value) {
    if (value == null || value.isEmpty) return 'pleaseEnterPassword'.tr(context);
    if (value.length < 6) return 'errorWeakPassword'.tr(context);
    return null;
  }
  String? validateConfirmPassword(BuildContext context, String? value) {
    if (value == null || value.isEmpty) return 'pleaseConfirmPassword'.tr(context);
    if (value != passwordController.text) return 'errorPasswordMismatch'.tr(context);
    return null;
  }

  Future<void> signUp(BuildContext context) async {
    FocusScope.of(context).unfocus();
    if (!formKey.currentState!.validate()) return;

    if (passwordController.text != confirmPasswordController.text) {
      ToastUtil.showErrorToast('errorPasswordMismatch'.tr(context));
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      // 1. Tạo Auth
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      String? token = await FirebaseMessaging.instance.getToken();

      // 2. Tạo Firestore Data (SỬA: username -> username)
      if (userCredential.user != null) {
        String defaultUsername = userCredential.user!.email!.split('@')[0];

        Map<String, dynamic> userData = {
          'uid': userCredential.user!.uid,
          'email': userCredential.user!.email,
          'username': defaultUsername, // <--- ĐÃ SỬA THÀNH username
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
          'fcmToken': token,
        };
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userCredential.user!.uid)
            .set(userData);
      }

      if (context.mounted) {
        ToastUtil.showToast('registerSuccess'.tr(context));
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SaveAccountPage(
              uid: userCredential.user!.uid,
              email: userCredential.user!.email!,
              passwordToSave: null,
            ),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      String message = 'loginFailed'.tr(context);
      if (e.code == 'weak-password') message = 'errorWeakPassword'.tr(context);
      else if (e.code == 'email-already-in-use') message = 'errorEmailInUse'.tr(context);
      else if (e.code == 'invalid-email') message = 'errorInvalidEmail'.tr(context);

      if (context.mounted) ToastUtil.showErrorToast(message);
    } catch (e) {
      if (context.mounted) ToastUtil.showErrorToast('errorUnknown'.tr(context));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void navigateToLogin(BuildContext context) {
    Navigator.pushReplacement(context, _createNoAnimationReplacementRoute(const Login()));
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }
}