// login_model.dart
import 'dart:convert';

// --- HẰNG SỐ LƯU TRỮ ---
// Key để lưu danh sách các tài khoản (dưới dạng List<String> JSON)
const String kSavedAccountsKey = 'saved_login_accounts';
// Key để lưu trạng thái "Không hiển thị lại" cảnh báo
const String kShowSaveLoginWarningKey = 'show_save_login_warning';

// --- LỚP MÔ HÌNH DỮ LIỆU ---
class SavedAccount {
  final String uid;
  final String email;
  final String? username; // Có thể null nếu không lấy được
  final String? avatarUrl; // Có thể null nếu không lấy được

  SavedAccount({
    required this.uid,
    required this.email,
    this.username,
    this.avatarUrl,
  });

  // Phương thức để chuyển đổi từ JSON (lấy từ SharedPreferences)
  factory SavedAccount.fromJson(String source) =>
      SavedAccount.fromMap(json.decode(source));

  // Phương thức để chuyển đổi từ Map
  factory SavedAccount.fromMap(Map<String, dynamic> map) {
    return SavedAccount(
      uid: map['uid'],
      email: map['email'],
      username: map['username'],
      avatarUrl: map['avatarUrl'],
    );
  }

  // Phương thức để chuyển đổi sang Map (để lưu vào JSON)
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'username': username,
      'avatarUrl': avatarUrl,
    };
  }

  // Phương thức để chuyển đổi sang JSON (để lưu vào SharedPreferences)
  String toJson() => json.encode(toMap());
}