// lib/follow/controllers/follow_profile_controller.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/services/localization/applocalizations.dart';
import '/services/utils/toastutil.dart';
import '/user/views/login_view.dart';
import '/user/views/register_view.dart';
import 'package:hypergram/services/notification_service.dart';

// --- THÊM IMPORT CHAT VIEW ---
import '../../messages/views/chat_view.dart';
// -----------------------------

class FollowProfileController {
  final String targetUserId; // ID của người mình đang xem

  FollowProfileController(this.targetUserId);

  String? get currentUserId => FirebaseAuth.instance.currentUser?.uid;
  String? get currentUserEmail => FirebaseAuth.instance.currentUser?.email;

  // (Phần Stream giữ nguyên như cũ)
  Stream<DocumentSnapshot<Map<String, dynamic>>> getTargetProfileStream() {
    return FirebaseFirestore.instance.collection('users').doc(targetUserId).snapshots();
  }

  Stream<DocumentSnapshot> getCurrentUserStream() {
    if (currentUserId == null) return const Stream.empty();
    return FirebaseFirestore.instance.collection('users').doc(currentUserId).snapshots();
  }

  Stream<QuerySnapshot> getPendingRequestStream() {
    if (currentUserId == null) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('followrequests')
        .where('senderId', isEqualTo: currentUserId)
        .where('receiverId', isEqualTo: targetUserId)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getTargetPostsStream(bool amIFollowing) {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance
        .collection('posts')
        .where('userId', isEqualTo: targetUserId)
        .orderBy('createdAt', descending: true);

    if (amIFollowing) {
      query = query.where('privacy', whereIn: ['public', 'followers']);
    } else {
      query = query.where('privacy', isEqualTo: 'public');
    }
    return query.snapshots();
  }

  // --- LOGIC MỚI: CHUYỂN ĐẾN MÀN HÌNH CHAT ---
  void navigateToChat(BuildContext context, String targetUserName) {
    if (currentUserId == null) {
      showLoginRequiredSheet(context);
      return;
    }

    // Tạo ID phòng chat: sắp xếp ID alpha-beta để đảm bảo tính duy nhất
    // Ví dụ: userA_userB luôn giống nhau dù ai là người bấm trước
    List<String> ids = [currentUserId!, targetUserId];
    ids.sort();
    String chatRoomId = ids.join("_");

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatPage(
          chatRoomId: chatRoomId,
          receiverName: targetUserName,
          receiverId: targetUserId,
        ),
      ),
    );
  }
  // -------------------------------------------

  // (Các hàm logic nghiệp vụ khác giữ nguyên: _checkAndCreateFriendship, _removeFriendship, toggleFollow...)
  Future<void> _checkAndCreateFriendship(BuildContext context) async { /* ... Code cũ ... */ }
  Future<void> _removeFriendship(String myId, String otherId) async { /* ... Code cũ ... */ }

  Future<void> toggleFollow(BuildContext context, String targetAccountType, bool amIFollowingThisPerson) async {
    // ... (Giữ nguyên logic Follow/Unfollow/Request từ file trước) ...
    // Để ngắn gọn, tôi không paste lại toàn bộ logic dài dòng ở đây
    // Bạn hãy giữ nguyên logic toggleFollow đã hoàn thiện ở bước trước nhé.
    final localizations = AppLocalizations.of(context);
    if (currentUserId == null) { showLoginRequiredSheet(context); return; }
    // ... (Logic xử lý Firestore Transaction) ...
  }

  // (UI Helpers)
  void showLoginRequiredSheet(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).padding.bottom),
          child: Container(
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(sheetContext).cardColor,
              borderRadius: BorderRadius.circular(16.0),
            ),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 40, height: 4, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                const Text("Bạn cần đăng nhập để thực hiện", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(child: ElevatedButton(onPressed: () { Navigator.pop(sheetContext); Navigator.push(context, MaterialPageRoute(builder: (context) => const Login())); }, child: Text(localizations.translate('login')))),
                    const SizedBox(width: 16),
                    Expanded(child: ElevatedButton(onPressed: () { Navigator.pop(sheetContext); Navigator.push(context, MaterialPageRoute(builder: (context) => const Register())); }, child: Text(localizations.translate('register')))),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}