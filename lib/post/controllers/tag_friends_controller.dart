// tag_friends_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/post/models/tag_friends_model.dart';

class TagFriendsController with ChangeNotifier {
  late TagFriendsModel _model;
  String? _currentUserId;

  TagFriendsController(List<String> initiallySelectedIds) {
    _model = TagFriendsModel(initiallySelectedIds);
    _currentUserId = FirebaseAuth.instance.currentUser?.uid;
  }

  // Getters
  TagFriendsModel get model => _model;
  String? get currentUserId => _currentUserId;

  // 1. STREAM: Lấy thông tin user hiện tại (để lấy danh sách 'friends')
  Stream<DocumentSnapshot>? getCurrentUserStream() {
    if (_currentUserId == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(_currentUserId)
        .snapshots();
  }

  // 2. STREAM: Lấy thông tin chi tiết của list bạn bè
  Stream<QuerySnapshot> getFriendsInfoStream(List<String> friendIds) {
    if (friendIds.isEmpty) {
      return const Stream.empty();
    }
    // Lưu ý: Firestore 'whereIn' chỉ hỗ trợ tối đa 10 phần tử (nếu list > 10 cần logic chia nhỏ)
    // Ở đây giữ nguyên logic cũ
    return FirebaseFirestore.instance
        .collection('users')
        .where(FieldPath.documentId, whereIn: friendIds)
        .snapshots();
  }

  // 3. LOGIC: Chọn/Bỏ chọn
  void toggleSelection(String userId, String displayName) {
    _model.toggle(userId, displayName);
    notifyListeners();
  }

  // 4. LOGIC: Lưu
  void onSave(BuildContext context) {
    Navigator.pop(context, _model.selectedUsers);
  }
}