// login_model.dart
import 'dart:convert';

const String kSavedAccountsKey = 'saved_login_accounts';
// Key mới cho cảnh báo (nếu còn dùng)
const String kShowSaveLoginWarningKey = 'show_save_login_warning';

class SavedAccount {
  final String uid;
  final String email;
  final String? username;
  final String? avatarUrl;
  final String? password; // <--- ĐÃ THÊM TRƯỜNG NÀY

  SavedAccount({
    required this.uid,
    required this.email,
    this.username,
    this.avatarUrl,
    this.password, // <--- ĐÃ THÊM VÀO CONSTRUCTOR
  });

  factory SavedAccount.fromJson(String source) =>
      SavedAccount.fromMap(json.decode(source));

  factory SavedAccount.fromMap(Map<String, dynamic> map) {
    return SavedAccount(
      uid: map['uid'],
      email: map['email'],
      username: map['username'],
      avatarUrl: map['avatarUrl'],
      password: map['password'], // <--- ĐỌC TỪ MAP
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'username': username,
      'avatarUrl': avatarUrl,
      'password': password, // <--- GHI VÀO MAP
    };
  }

  String toJson() => json.encode(toMap());
}