// user/controllers/login_controller.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hypergram/glassnavbar/views/main_nav_view.dart';
import '../views/save_account_view.dart';

import '../models/login_model.dart';
import '../views/register_view.dart';
import '../views/forget_password_view.dart';
import '/services/localization/stringextensions.dart';
import '/services/utils/toastutil.dart';

// ... (Helper Routes giữ nguyên) ...
Route _createNoAnimationRoute(Widget page) {
  return PageRouteBuilder(pageBuilder: (context, animation, secondaryAnimation) => page, transitionDuration: Duration.zero, reverseTransitionDuration: Duration.zero);
}
Route _createNoAnimationReplacementRoute(Widget page) {
  return PageRouteBuilder(pageBuilder: (context, animation, secondaryAnimation) => page, transitionDuration: Duration.zero, reverseTransitionDuration: Duration.zero);
}

class LoginController with ChangeNotifier {
  bool _isLoading = true;
  bool _rememberPassword = false;
  bool _showEmailForm = false;
  bool _showSaveInfoWarning = true;

  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController(); // Dùng chung cho Email hoặc Username
  final passwordController = TextEditingController();

  List<SavedAccount> _savedAccounts = [];
  SavedAccount? _selectedAccount;

  // Getters
  bool get isLoading => _isLoading;
  bool get rememberPassword => _rememberPassword;
  List<SavedAccount> get savedAccounts => _savedAccounts;
  SavedAccount? get selectedAccount => _selectedAccount;
  bool get showEmailForm => _showEmailForm;
  bool get showSaveInfoWarning => _showSaveInfoWarning;

  Future<void> init() async {
    await _loadWarningPreference();
    await _loadSavedAccounts();
    if (_savedAccounts.isEmpty) {
      _showEmailForm = true;
    }
    _isLoading = false;
    notifyListeners();
  }

  // ... (Các hàm Load/Save/Delete Account giữ nguyên) ...
  Future<void> _loadSavedAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> accountsJson = prefs.getStringList(kSavedAccountsKey) ?? [];
    _savedAccounts = accountsJson.map((json) => SavedAccount.fromJson(json)).toList();
  }
  Future<void> _saveAccountsToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> accountsJson = _savedAccounts.map((acc) => acc.toJson()).toList();
    await prefs.setStringList(kSavedAccountsKey, accountsJson);
  }
  Future<void> deleteSavedAccount(String uid) async {
    _savedAccounts.removeWhere((acc) => acc.uid == uid);
    await _saveAccountsToPrefs();
    if (_savedAccounts.isEmpty) _showEmailForm = true;
    notifyListeners();
  }

  void selectAccount(BuildContext context, SavedAccount account) {
    _selectedAccount = account;
    emailController.text = account.email;
    if (account.password != null && account.password!.isNotEmpty) {
      passwordController.text = account.password!;
      _rememberPassword = true;
      signIn(context, isAutoLogin: true);
    } else {
      _showEmailForm = false;
      passwordController.clear();
      _rememberPassword = false;
      notifyListeners();
    }
  }

  void unselectAccount() {
    _selectedAccount = null;
    _showEmailForm = true;
    emailController.clear();
    passwordController.clear();
    _rememberPassword = false;
    notifyListeners();
  }

  void goToList() {
    _selectedAccount = null;
    _showEmailForm = false;
    notifyListeners();
  }

  Future<void> _loadWarningPreference() async {
    final prefs = await SharedPreferences.getInstance();
    _showSaveInfoWarning = prefs.getBool(kShowSaveLoginWarningKey) ?? true;
  }
  Future<void> updateWarningPreference(bool shouldShow) async {
    _showSaveInfoWarning = shouldShow;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kShowSaveLoginWarningKey, shouldShow);
    notifyListeners();
  }
  void disableWarningForever() async { await updateWarningPreference(false); }
  void onRememberPasswordTapped(bool? newValue) {
    _rememberPassword = newValue ?? false;
    notifyListeners();
  }

  // --- VALIDATION (CẬP NHẬT: Cho phép nhập Username) ---
  String? validateEmail(BuildContext context, String? value) {
    if (value == null || value.trim().isEmpty) return 'Vui lòng nhập email hoặc tên người dùng';
    // Không check regex email chặt chẽ ở đây nữa vì có thể là username
    return null;
  }
  String? validatePassword(BuildContext context, String? value) {
    if (value == null || value.isEmpty) return 'pleaseEnterPassword'.tr(context);
    return null;
  }

  // --- LOGIC ĐĂNG NHẬP (HỖ TRỢ USERNAME) ---
  Future<void> signIn(BuildContext context, {bool isAutoLogin = false}) async {
    if (!isAutoLogin) {
      FocusScope.of(context).unfocus();
      if (!formKey.currentState!.validate()) return;
    }

    _isLoading = true;
    notifyListeners();

    // Input có thể là Email hoặc Username
    String inputIdentifier = _selectedAccount?.email ?? emailController.text.trim();
    String password = passwordController.text.trim();

    try {
      String emailToLogin = inputIdentifier;

      // Nếu input không chứa '@', coi như là Username -> Tìm Email từ Firestore
      if (!inputIdentifier.contains('@')) {
        final query = await FirebaseFirestore.instance
            .collection('users')
            .where('username', isEqualTo: inputIdentifier)
            .limit(1)
            .get();

        if (query.docs.isNotEmpty) {
          emailToLogin = query.docs.first.data()['email'];
          print("Tìm thấy email từ username: $emailToLogin");
        } else {
          // Không tìm thấy username
          throw FirebaseAuthException(code: 'user-not-found');
        }
      }

      // Đăng nhập bằng Email
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: emailToLogin, password: password);

      final user = userCredential.user;
      if (user == null) throw Exception("User null");

      try {
        String? token = await FirebaseMessaging.instance.getToken();
        if (token != null) {
          await FirebaseFirestore.instance.collection('users').doc(user.uid).update({'fcmToken': token});
        }
      } catch (e) { print(e); }

      if (context.mounted) {
        ToastUtil.showToast('loginSuccess'.tr(context));

        if (isAutoLogin) {
          _goToMain(context);
        } else {
          bool isAlreadySaved = await _checkIfAccountSaved(user.uid);
          if (isAlreadySaved) {
            if (_rememberPassword) {
              await _updateSavedAccountPassword(user.uid, password);
            }
            _goToMain(context);
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => SaveAccountPage(
                  uid: user.uid,
                  email: user.email!,
                  passwordToSave: _rememberPassword ? password : null,
                ),
              ),
            );
          }
        }
      }
    } on FirebaseAuthException catch (e) {
      String message = 'loginFailed'.tr(context);
      if (e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential') {
        message = 'Sai thông tin đăng nhập';
      } else if (e.code == 'invalid-email') {
        message = 'errorInvalidEmail'.tr(context);
      }
      if (context.mounted) ToastUtil.showErrorToast(message);
    } catch (e) {
      if (context.mounted) ToastUtil.showErrorToast('Error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- HELPER: CẬP NHẬT MẬT KHẨU ---
  Future<void> _updateSavedAccountPassword(String uid, String newPassword) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> accountsJson = prefs.getStringList(kSavedAccountsKey) ?? [];
    List<SavedAccount> list = accountsJson.map((j) => SavedAccount.fromJson(j)).toList();
    int index = list.indexWhere((acc) => acc.uid == uid);
    if (index != -1) {
      SavedAccount old = list[index];
      SavedAccount updated = SavedAccount(
          uid: old.uid, email: old.email, username: old.username, avatarUrl: old.avatarUrl, password: newPassword
      );
      list[index] = updated;
      List<String> newListJson = list.map((acc) => acc.toJson()).toList();
      await prefs.setStringList(kSavedAccountsKey, newListJson);
      _savedAccounts = list;
    }
  }

  Future<bool> _checkIfAccountSaved(String uid) async {
    for (var acc in _savedAccounts) {
      if (acc.uid == uid) return true;
    }
    return false;
  }

  void _goToMain(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const MainTabs()),
          (Route<dynamic> route) => false,
    );
  }

  // --- FETCH PROFILE (SỬA: username -> username) ---
  Future<Map<String, String?>> _fetchUserProfile(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists) {
        return {
          'username': doc.data()?['username'] as String?, // <--- ĐÃ SỬA
          'avatarUrl': doc.data()?['avatarUrl'] as String?,
        };
      }
    } catch (e) { print(e); }
    return {'username': null, 'avatarUrl': null};
  }

  void navigateToRegister(BuildContext context) {
    Navigator.pushReplacement(context, _createNoAnimationReplacementRoute(const Register()));
  }
  void navigateToForgetPassword(BuildContext context) {
    Navigator.push(context, _createNoAnimationRoute(const ForgetPasswd()));
  }
  void _showSaveInfoWarningSheet(BuildContext context) {}

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}