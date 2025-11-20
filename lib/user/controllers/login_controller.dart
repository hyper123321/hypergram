// login_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:hypergram/services/localization/applocalizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/user/models/login_model.dart';
import '/user/views/register_view.dart';
import '/user/views/forget_password_view.dart';
import '/services/localization/stringextensions.dart';
import '/services/utils/toastutil.dart';


// --- HÀM HELPER ĐIỀU HƯỚNG ---
Route _createNoAnimationRoute(Widget page) {
  return PageRouteBuilder(
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
  );
}
Route _createNoAnimationReplacementRoute(Widget page) {
  return PageRouteBuilder(
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
  );
}

class LoginController with ChangeNotifier {
  // 1. STATE
  bool _isLoading = true;
  bool _rememberMe = false;
  bool _showSaveInfoWarning = true;
  bool _showEmailForm = false;

  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  List<SavedAccount> _savedAccounts = [];
  SavedAccount? _selectedAccount;

  // 2. GETTERS
  bool get isLoading => _isLoading;
  bool get rememberMe => _rememberMe;
  List<SavedAccount> get savedAccounts => _savedAccounts;
  SavedAccount? get selectedAccount => _selectedAccount;
  bool get showEmailForm => _showEmailForm;

  // 3. KHỞI TẠO
  Future<void> init() async {
    await _loadWarningPreference();
    await _loadSavedAccounts();

    if (_savedAccounts.isEmpty) {
      _showEmailForm = true;
    }

    _isLoading = false;
    notifyListeners();
  }

  // 4. LOGIC QUẢN LÝ TÀI KHOẢN ĐÃ LƯU
  Future<void> _loadSavedAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> accountsJson = prefs.getStringList(kSavedAccountsKey) ?? [];
    _savedAccounts =
        accountsJson.map((json) => SavedAccount.fromJson(json)).toList();
  }

  Future<void> _saveAccountsToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> accountsJson =
    _savedAccounts.map((acc) => acc.toJson()).toList();
    await prefs.setStringList(kSavedAccountsKey, accountsJson);
  }

  Future<void> deleteSavedAccount(String uid) async {
    _savedAccounts.removeWhere((acc) => acc.uid == uid);
    await _saveAccountsToPrefs();
    if (_savedAccounts.isEmpty) {
      _showEmailForm = true;
    }
    notifyListeners();
  }

  void selectAccount(SavedAccount account) {
    _selectedAccount = account;
    _showEmailForm = false;
    emailController.text = account.email;
    passwordController.clear();
    notifyListeners();
  }

  void unselectAccount() {
    _selectedAccount = null;
    _showEmailForm = true;
    emailController.clear();
    passwordController.clear();
    notifyListeners();
  }

  void goToList() {
    _selectedAccount = null;
    _showEmailForm = false;
    notifyListeners();
  }

  // 5. LOGIC CẢNH BÁO & PREFS
  Future<void> _loadWarningPreference() async {
    final prefs = await SharedPreferences.getInstance();
    _showSaveInfoWarning = prefs.getBool(kShowSaveLoginWarningKey) ?? true;
  }

  Future<void> disableWarningForever() async {
    _showSaveInfoWarning = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kShowSaveLoginWarningKey, false);
    notifyListeners();
  }

  void onSaveInfoTapped(BuildContext context, bool? newValue) {
    _rememberMe = newValue ?? false;
    notifyListeners();
    if (_rememberMe && _showSaveInfoWarning) {
      _showSaveInfoWarningSheet(context);
    }
  }

  // 6. VALIDATION
  String? validateEmail(BuildContext context, String? value) {
    if (value == null || value.trim().isEmpty) return 'pleaseEnterEmail'.tr(context);
    if (!RegExp(r'\S+@\S+\.\S+').hasMatch(value)) return 'errorInvalidEmail'.tr(context);
    return null;
  }
  String? validatePassword(BuildContext context, String? value) {
    if (value == null || value.isEmpty) return 'pleaseEnterPassword'.tr(context);
    return null;
  }

  // 7. LOGIC ĐĂNG NHẬP (QUAN TRỌNG NHẤT)
  Future<void> signIn(BuildContext context) async {
    FocusScope.of(context).unfocus();
    if (!formKey.currentState!.validate()) return;

    _isLoading = true;
    notifyListeners();

    final String email = _selectedAccount?.email ?? emailController.text.trim();
    final String password = passwordController.text.trim();

    try {
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);

      final user = userCredential.user;
      if (user == null) throw Exception("User null");

      print('Đăng nhập thành công: ${user.email}');

      // --- LƯU TOKEN ĐỂ NHẬN THÔNG BÁO ---
      try {
        String? token = await FirebaseMessaging.instance.getToken();
        if (token != null) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .update({'fcmToken': token});
          print("--> Đã cập nhật Token mới cho User: $token");
        }
      } catch (e) {
        print("Lỗi lưu token khi login: $e");
      }
      // -----------------------------------

      if (_rememberMe) {
        final profile = await _fetchUserProfile(user.uid);
        final account = SavedAccount(
          uid: user.uid,
          email: user.email!,
          username: profile['username'],
          avatarUrl: profile['avatarUrl'],
        );
        _savedAccounts.removeWhere((acc) => acc.uid == user.uid);
        _savedAccounts.add(account);
        await _saveAccountsToPrefs();
      }

      if (context.mounted) {
        ToastUtil.showToast('loginSuccess'.tr(context));
        await Future.delayed(const Duration(milliseconds: 800));
        if (context.mounted && Navigator.canPop(context)) {
          Navigator.pop(context);
        }
      }
    } on FirebaseAuthException catch (e) {
      String message = 'loginFailed'.tr(context);
      if (e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential') {
        message = 'errorWrongEmailPassword'.tr(context);
      } else if (e.code == 'invalid-email') {
        message = 'errorInvalidEmail'.tr(context);
      }
      if (context.mounted) ToastUtil.showErrorToast(message);
    } catch (e) {
      if (context.mounted) ToastUtil.showErrorToast('errorUnknown'.tr(context));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // 8. FETCH PROFILE
  Future<Map<String, String?>> _fetchUserProfile(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists) {
        return {
          'username': doc.data()?['displayName'] as String?, // displayName khớp với Firestore của bạn
          'avatarUrl': doc.data()?['avatarUrl'] as String?,
        };
      }
    } catch (e) {
      print("Lỗi lấy profile: $e");
    }
    return {'username': null, 'avatarUrl': null};
  }

  // 9. ĐIỀU HƯỚNG
  void navigateToRegister(BuildContext context) {
    Navigator.pushReplacement(
        context, _createNoAnimationReplacementRoute(const Register()));
  }

  void navigateToForgetPassword(BuildContext context) {
    Navigator.push(context, _createNoAnimationRoute(const ForgetPasswd()));
  }

  // 10. SHOW SHEET
  void _showSaveInfoWarningSheet(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final horizontalPadding = screenWidth * 0.03;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return ChangeNotifierProvider.value(
          value: this,
          child: StatefulBuilder(
            builder: (BuildContext context, StateSetter setSheetState) {
              return Padding(
                padding: EdgeInsets.only(
                    bottom: MediaQuery.of(sheetContext).padding.bottom),
                child: Padding(
                  padding: EdgeInsets.only(
                    left: horizontalPadding,
                    right: horizontalPadding,
                    bottom: (screenWidth * 0.03),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Theme.of(sheetContext).cardColor,
                      borderRadius: BorderRadius.circular(16.0),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 8.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 40, height: 4,
                            margin: const EdgeInsets.only(bottom: 16.0),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade400,
                              borderRadius: BorderRadius.circular(2.0),
                            ),
                          ),
                          Center(
                            child: Text("Lưu thông tin đăng nhập", textAlign: TextAlign.center, style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
                          ),
                          const SizedBox(height: 16),
                          Text("Tính năng này sẽ lưu email, tên người dùng và ảnh đại diện...", textAlign: TextAlign.center, style: Theme.of(sheetContext).textTheme.bodyMedium),
                          const SizedBox(height: 16),
                          Consumer<LoginController>(
                            builder: (context, controller, child) => CheckboxListTile(
                              title: Text("Không hiển thị lại"),
                              value: !controller._showSaveInfoWarning,
                              onChanged: (bool? newValue) {
                                if (newValue == true) controller.disableWarningForever();
                              },
                              controlAffinity: ListTileControlAffinity.leading,
                              contentPadding: EdgeInsets.zero,
                              activeColor: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 8.0),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 44), backgroundColor: colorScheme.primary, foregroundColor: colorScheme.onPrimary),
                            onPressed: () => Navigator.pop(sheetContext),
                            child: const Text("Đồng ý"),
                          ),
                          const SizedBox(height: 8.0),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}