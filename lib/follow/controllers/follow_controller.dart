// follow_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/services/localization/applocalizations.dart';
import '/services/utils/toastutil.dart';
import '/user/views/login_view.dart'; // Đường dẫn tới Login View mới
import '/user/views/register_view.dart';


class FollowController {
  // 1. QUẢN LÝ AUTH & USER HIỆN TẠI
  String? get currentUserId => FirebaseAuth.instance.currentUser?.uid;
  String? get currentUserEmail => FirebaseAuth.instance.currentUser?.email;

  String _currentUserDisplayName = "Ai đó";

  Future<void> fetchCurrentUsername() async {
    if (currentUserId == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(currentUserId!).get();
      if (doc.exists && doc.data() != null) {
        _currentUserDisplayName = (doc.data()! as Map<String, dynamic>)['displayName'] ?? "Ai đó";
      }
    } catch (e) {
      print("Lỗi lấy tên user: $e");
    }
  }

  // 2. CÁC STREAMS DỮ LIỆU
  Stream<DocumentSnapshot>? getCurrentUserStream() {
    if (currentUserId == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(currentUserId).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>?> getOutgoingRequestsStream() {
    if (currentUserId == null) return Stream.value(null);
    return FirebaseFirestore.instance.collection('followrequests')
        .where('senderId', isEqualTo: currentUserId)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getIncomingRequestsStream() {
    return FirebaseFirestore.instance.collection('followrequests')
        .where('receiverId', isEqualTo: currentUserId)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getUsersByIdsStream(List<String> ids) {
    if (ids.isEmpty) return Stream.empty();
    return FirebaseFirestore.instance
        .collection('users')
        .where(FieldPath.documentId, whereIn: ids)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getAllUsersStream() {
    return FirebaseFirestore.instance.collection('users').snapshots();
  }

  // 3. CÁC HÀNH ĐỘNG LOGIC (ACTIONS)

  Future<void> _sendNotification(String targetUserId, String type) async {
    if (currentUserId == null || currentUserId == targetUserId) return;
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(targetUserId)
          .collection('userNotifications')
          .add({
        'type': type,
        'fromUserId': currentUserId,
        'fromUsername': _currentUserDisplayName,
        'postId': null,
        'commentPreview': null,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });
    } catch (e) {
      print("Lỗi gửi thông báo: $e");
    }
  }

  // Logic Follow/Unfollow/Request (ĐÃ SỬA LỖI TOAST)
  Future<void> toggleFollow(BuildContext context, String targetUserId, String targetAccountType, bool amIFollowingThisPerson) async {
    final localizations = AppLocalizations.of(context);

    if (currentUserId == null) return;
    if (currentUserId == targetUserId) return;

    final currentUserRef = FirebaseFirestore.instance.collection('users').doc(currentUserId);
    final targetUserRef = FirebaseFirestore.instance.collection('users').doc(targetUserId);
    final isPrivate = targetAccountType == 'private';

    final pendingRequestQuery = FirebaseFirestore.instance.collection('followrequests')
        .where('senderId', isEqualTo: currentUserId)
        .where('receiverId', isEqualTo: targetUserId)
        .where('status', isEqualTo: 'pending');

    try {
      if (amIFollowingThisPerson) {
        // BỎ THEO DÕI
        await FirebaseFirestore.instance.runTransaction((transaction) async {
          final targetUserDoc = await transaction.get(targetUserRef);
          int targetFollowerCount = (targetUserDoc.data() as Map<String, dynamic>?)?['followerCount'] ?? 0;
          transaction.update(currentUserRef, {'friends': FieldValue.arrayRemove([targetUserId])});
          transaction.update(targetUserRef, {
            'followerCount': targetFollowerCount > 0 ? targetFollowerCount - 1 : 0,
            'followers': FieldValue.arrayRemove([currentUserId])
          });
        });
        // Hiển thị Toast ngay
        ToastUtil.showToast(localizations.translate('unfollow'));

      } else if (isPrivate) {
        // GỬI/HỦY YÊU CẦU (PRIVATE)
        final existingReq = await pendingRequestQuery.get();

        if (existingReq.docs.isNotEmpty) {
          // Kịch bản: Hủy yêu cầu
          await FirebaseFirestore.instance.runTransaction((transaction) async {
            transaction.delete(existingReq.docs.first.reference);
          });
          // --- SỬA LỖI: Bỏ check context.mounted cho ToastUtil ---
          ToastUtil.showToast("Đã hủy yêu cầu theo dõi.");
        } else {
          // Kịch bản: Gửi yêu cầu mới
          final targetUserDoc = await targetUserRef.get();
          await FirebaseFirestore.instance.collection('followrequests').add({
            'senderId': currentUserId,
            'receiverId': targetUserId,
            'senderEmail': currentUserEmail ?? '',
            'receiverEmail': (targetUserDoc.data()?['email']) ?? '',
            'timestamp': FieldValue.serverTimestamp(),
            'status': 'pending',
          });

          // --- SỬA LỖI: Hiện Toast trước khi gửi Noti ---
          ToastUtil.showToast("Đã gửi yêu cầu theo dõi.");

          _sendNotification(targetUserId, 'follow_request');
        }
      } else {
        // THEO DÕI NGAY (PUBLIC)
        await FirebaseFirestore.instance.runTransaction((transaction) async {
          final targetUserDoc = await transaction.get(targetUserRef);
          int targetFollowerCount = (targetUserDoc.data() as Map<String, dynamic>?)?['followerCount'] ?? 0;
          transaction.update(currentUserRef, {'friends': FieldValue.arrayUnion([targetUserId])});
          transaction.update(targetUserRef, {
            'followerCount': targetFollowerCount + 1,
            'followers': FieldValue.arrayUnion([currentUserId])
          });
        });

        // Hiện Toast ngay
        ToastUtil.showToast("Đã theo dõi");
        _sendNotification(targetUserId, 'follow');
      }
    } catch (e) {
      print("Lỗi toggleFollow: $e");
      // Vẫn giữ check context cho Error Toast vì nó cần context để định vị (tuỳ thư viện)
      // Nhưng với ToastUtil thường thì không cần. Tôi bỏ check luôn để đảm bảo hiện lỗi.
      ToastUtil.showErrorToast('Lỗi: ${e.toString()}');
    }
  }

  // Logic Xử lý yêu cầu (Accept/Decline)
  Future<void> handleRequest(BuildContext context, String requestId, String senderId, bool accept) async {
    if (currentUserId == null) return;

    final requestRef = FirebaseFirestore.instance.collection('followrequests').doc(requestId);
    final currentUserRef = FirebaseFirestore.instance.collection('users').doc(currentUserId);
    final senderUserRef = FirebaseFirestore.instance.collection('users').doc(senderId);

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final requestDoc = await transaction.get(requestRef);
        final currentUserDoc = await transaction.get(currentUserRef);

        if (!requestDoc.exists || requestDoc['status'] != 'pending') return;
        if (!currentUserDoc.exists) return;

        int currentFollowerCount = (currentUserDoc.data() as Map<String, dynamic>?)?['followerCount'] ?? 0;
        transaction.delete(requestRef);

        if (accept) {
          transaction.update(senderUserRef, {'friends': FieldValue.arrayUnion([currentUserId])});
          transaction.update(currentUserRef, {
            'followerCount': currentFollowerCount + 1,
            'followers': FieldValue.arrayUnion([senderId])
          });
          _sendNotification(senderId, 'follow');
        }
      });

      ToastUtil.showToast(accept ? "Đã xác nhận yêu cầu." : "Đã hủy yêu cầu.");

    } catch (e) {
      print("Lỗi handleRequest: $e");
      ToastUtil.showErrorToast('Lỗi: ${e.toString()}');
    }
  }

  // 4. ĐIỀU HƯỚNG ĐẾN MÀN HÌNH LOGIN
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
                Text("Bạn cần đăng nhập để theo dõi", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          Navigator.push(context, MaterialPageRoute(builder: (context) => const Login()));
                        },
                        child: Text(localizations.translate('login')),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          Navigator.push(context, MaterialPageRoute(builder: (context) => const Register()));
                        },
                        child: Text(localizations.translate('register')),
                      ),
                    ),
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