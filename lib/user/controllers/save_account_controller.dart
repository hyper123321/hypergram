// user/controllers/save_account_controller.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hypergram/glassnavbar/views/main_nav_view.dart';
import '../models/login_model.dart';
import '../models/save_account_model.dart';

class SaveAccountController with ChangeNotifier {
  final String uid;
  final String email;
  final String? passwordToSave;

  late SaveAccountModel _model;

  SaveAccountController({
    required this.uid,
    required this.email,
    this.passwordToSave,
  }) {
    _model = SaveAccountModel();
  }

  // Getter chuẩn: model
  SaveAccountModel get model => _model;

  // 1. Lấy thông tin user
  Future<void> fetchUserInfo() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists) {
        final data = doc.data();
        _model.username = data?['username'];
        _model.avatarUrl = data?['avatarUrl'];
      }
    } catch (e) {
      print("Lỗi lấy thông tin user: $e");
    } finally {
      _model.isLoading = false;
      notifyListeners();
    }
  }

  // 2. Lưu tài khoản
  Future<void> saveAccount(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> accountsJson = prefs.getStringList(kSavedAccountsKey) ?? [];

    List<SavedAccount> savedAccounts = accountsJson
        .map((json) => SavedAccount.fromJson(json))
        .toList();

    final newAccount = SavedAccount(
      uid: uid,
      email: email,
      username: _model.username,
      avatarUrl: _model.avatarUrl,
      password: passwordToSave,
    );

    savedAccounts.removeWhere((acc) => acc.uid == uid);
    savedAccounts.add(newAccount);

    final List<String> newAccountsJson = savedAccounts.map((acc) => acc.toJson()).toList();
    await prefs.setStringList(kSavedAccountsKey, newAccountsJson);

    _navigateToMain(context);
  }

  // 3. Bỏ qua
  void skipSaving(BuildContext context) {
    _navigateToMain(context);
  }

  // 4. Điều hướng
  void _navigateToMain(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const MainTabs()),
          (Route<dynamic> route) => false,
    );
  }
}