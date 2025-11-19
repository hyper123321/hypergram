// login_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hypergram/services/localization/applocalizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/user/models/login_model.dart';
import '/user/views/register_view.dart';
import '/user/views/forget_password_view.dart';
import '/services/localization/stringextensions.dart';
import '/services/utils/toastutil.dart';

// --- HÀM HELPER ĐIỀU HƯỚNG (GIỮ NGUYÊN) ---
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
// --- KẾT THÚC HÀM HELPER ---

class LoginController with ChangeNotifier {
  // 1. STATE
  bool _isLoading = true;
  bool _rememberMe = false;
  bool _showSaveInfoWarning = true;

  // --- THÊM STATE MỚI ĐỂ SỬA LỖI ---
  bool _showEmailForm = false;
  // --- KẾT THÚC THÊM ---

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
  bool get showEmailForm => _showEmailForm; // Getter cho state mới

  // 3. KHỞI TẠO
  Future<void> init() async {
    await _loadWarningPreference();
    await _loadSavedAccounts();

    // Nếu không có tài khoản nào, tự động hiển thị form email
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
    // Nếu xóa hết, chuyển về form email
    if (_savedAccounts.isEmpty) {
      _showEmailForm = true;
    }
    notifyListeners();
  }

  void selectAccount(SavedAccount account) {
    _selectedAccount = account;
    _showEmailForm = false; // Ẩn form email
    emailController.text = account.email;
    passwordController.clear();
    notifyListeners();
  }

  // Sửa logic: "Đăng nhập tài khoản khác"
  void unselectAccount() {
    _selectedAccount = null;
    _showEmailForm = true; // <-- SỬA LỖI: Hiển thị form email
    emailController.clear();
    passwordController.clear();
    notifyListeners();
  }

  // Sửa logic: Nút "Back" từ form email về list
  void goToList() {
    _selectedAccount = null;
    _showEmailForm = false; // <-- SỬA LỖI: Ẩn form email để quay lại list
    notifyListeners();
  }


  // 5. LOGIC QUẢN LÝ CẢNH BÁO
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

  void setRememberMe(bool? newValue) {
    _rememberMe = newValue ?? false;
    notifyListeners();
  }

  void onSaveInfoTapped(BuildContext context, bool? newValue) {
    setRememberMe(newValue);
    if (_rememberMe && _showSaveInfoWarning) {
      _showSaveInfoWarningSheet(context);
    }
  }

  // 6. LOGIC VALIDATION (Giữ nguyên)
  String? validateEmail(BuildContext context, String? value) {
    if (value == null || value.trim().isEmpty) return 'pleaseEnterEmail'.tr(context);
    if (!RegExp(r'\S+@\S+\.\S+').hasMatch(value)) return 'errorInvalidEmail'.tr(context);
    return null;
  }
  String? validatePassword(BuildContext context, String? value) {
    if (value == null || value.isEmpty) return 'pleaseEnterPassword'.tr(context);
    return null;
  }

  // 7. LOGIC ĐĂNG NHẬP (Giữ nguyên)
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

      if (_rememberMe) {
        final profile = await _fetchUserProfile(user.uid);
        final account = SavedAccount(
          uid: user.uid,
          email: user.email!,
          username: profile['displayName'],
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
      String message;
      if (e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential') {
        message = 'errorWrongEmailPassword'.tr(context);
      } else if (e.code == 'invalid-email') {
        message = 'errorInvalidEmail'.tr(context);
      } else {
        message = 'loginFailed'.tr(context);
      }
      if (context.mounted) ToastUtil.showErrorToast(message);
    } catch (e) {
      if (context.mounted) ToastUtil.showErrorToast('errorUnknown'.tr(context));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // 8. LOGIC LẤY THÔNG TIN USER (Giữ nguyên)
  Future<Map<String, String?>> _fetchUserProfile(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists) {
        return {
          // TODO: Đảm bảo tên trường 'username' là chính xác
          'displayName': doc.data()?['displayName'] as String?,
          // TODO: Đảm bảo tên trường 'avatarUrl' là chính xác
          'avatarUrl': doc.data()?['avatarUrl'] as String?,
        };
      }
    } catch (e) {
      print("Lỗi lấy profile: $e");
    }
    return {'displayName': null, 'avatarUrl': null};
  }

  // 9. LOGIC ĐIỀU HƯỚNG (Giữ nguyên)
  void navigateToRegister(BuildContext context) {
    Navigator.pushReplacement(
        context, _createNoAnimationReplacementRoute(const Register()));
  }

  void navigateToForgetPassword(BuildContext context) {
    Navigator.push(context, _createNoAnimationRoute(const ForgetPasswd()));
  }

  // 10. GIAO DIỆN (UI) CHO BOTTOM SHEET (Đã thêm nút "Đồng ý")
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
        // Cung cấp (provide) instance của controller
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
                            child: Text(
                              "Lưu thông tin đăng nhập", // TODO: Thêm vào file dịch
                              textAlign: TextAlign.center,
                              style: Theme.of(sheetContext)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "Tính năng này sẽ lưu email, tên người dùng và ảnh đại diện của bạn vào thiết bị này. Bạn sẽ chỉ cần nhập mật khẩu cho lần đăng nhập sau.", // TODO: Thêm vào file dịch
                            textAlign: TextAlign.center,
                            style: Theme.of(sheetContext).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 16),
                          Consumer<LoginController>(
                            builder: (context, controller, child) => CheckboxListTile(
                              title: Text("Không hiển thị lại"), // TODO: Thêm vào file dịch
                              value: !controller._showSaveInfoWarning,
                              onChanged: (bool? newValue) {
                                if (newValue == true) {
                                  controller.disableWarningForever();
                                }
                              },
                              controlAffinity: ListTileControlAffinity.leading,
                              contentPadding: EdgeInsets.zero,
                              activeColor: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 8.0),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 44),
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                            ),
                            onPressed: () {
                              Navigator.pop(sheetContext); // Đóng bottom sheet
                            },
                            child: const Text("Đồng ý"), // TODO: Dịch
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

  // 11. HỦY BỎ (DISPOSE)
  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}