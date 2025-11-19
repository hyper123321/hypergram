// select_follow_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/post/models/select_follow_model.dart';

class SelectFollowController with ChangeNotifier {
  late SelectFollowModel _model;
  String? _currentUserId;

  SelectFollowController({
    required String selectionType,
    required List<String> initialIds,
  }) {
    _model = SelectFollowModel(
      selectionType: selectionType,
      initialIds: initialIds,
    );
    _currentUserId = FirebaseAuth.instance.currentUser?.uid;
  }

  // Getters
  SelectFollowModel get model => _model;

  // 1. STREAM: Lấy danh sách người đang theo dõi mình
  Stream<QuerySnapshot>? getFollowersStream() {
    if (_currentUserId == null) return null;

    // Logic: Tìm trong collection 'users', những ai có 'friends' chứa ID của mình
    // (Tức là họ đang follow mình)
    return FirebaseFirestore.instance
        .collection('users')
        .where('friends', arrayContains: _currentUserId)
        .snapshots();
  }

  // 2. LOGIC: Chọn / Bỏ chọn
  void toggleSelection(String userId) {
    _model.toggle(userId);
    notifyListeners(); // Cập nhật UI (Checkbox)
  }

  // 3. LOGIC: Lưu và quay lại
  void onSave(BuildContext context) {
    // Trả về danh sách List<String> cho màn hình CreatePost
    Navigator.pop(context, _model.selectedIds.toList());
  }
}