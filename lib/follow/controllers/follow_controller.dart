// follow/controllers/follow_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hypergram/user/views/register_view.dart';
import '/services/localization/applocalizations.dart';
import '/services/utils/toastutil.dart';
import '/user/views/login_view.dart';
import '/user/views/register_view.dart';
import 'package:hypergram/services/notification_service.dart'; // Import Service

class FollowController {
  String? get currentUserId => FirebaseAuth.instance.currentUser?.uid;
  String? get currentUserEmail => FirebaseAuth.instance.currentUser?.email;

  // Các hàm Stream (Giữ nguyên)
  Future<void> fetchCurrentUsername() async {
    // Không cần thiết nữa vì NotificationService tự lo việc lấy tên
  }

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
    if (ids.isEmpty) return const Stream.empty();
    return FirebaseFirestore.instance.collection('users').where(FieldPath.documentId, whereIn: ids).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getAllUsersStream() {
    return FirebaseFirestore.instance.collection('users').snapshots();
  }

  // --- LOGIC TOGGLE FOLLOW ---
  Future<void> toggleFollow(BuildContext context, String targetUserId, String targetAccountType, bool amIFollowingThisPerson) async {
    final localizations = AppLocalizations.of(context);

    if (currentUserId == null) {
      showLoginRequiredSheet(context);
      return;
    }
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
        // UNFOLLOW (Không gửi noti)
        await FirebaseFirestore.instance.runTransaction((transaction) async {
          final targetUserDoc = await transaction.get(targetUserRef);
          int targetFollowerCount = (targetUserDoc.data() as Map<String, dynamic>?)?['followerCount'] ?? 0;
          transaction.update(currentUserRef, {'friends': FieldValue.arrayRemove([targetUserId])});
          transaction.update(targetUserRef, {
            'followerCount': targetFollowerCount > 0 ? targetFollowerCount - 1 : 0,
            'followers': FieldValue.arrayRemove([currentUserId])
          });
        });
        ToastUtil.showToast(localizations.translate('unfollow'));

      } else if (isPrivate) {
        // PRIVATE: REQUEST
        final existingReq = await pendingRequestQuery.get();
        if (existingReq.docs.isNotEmpty) {
          // Hủy yêu cầu
          await FirebaseFirestore.instance.runTransaction((transaction) async {
            transaction.delete(existingReq.docs.first.reference);
          });
          ToastUtil.showToast("Đã hủy yêu cầu theo dõi.");
        } else {
          // Gửi yêu cầu mới
          final targetUserDoc = await targetUserRef.get();
          await FirebaseFirestore.instance.collection('followrequests').add({
            'senderId': currentUserId,
            'receiverId': targetUserId,
            'senderEmail': currentUserEmail ?? '',
            'receiverEmail': (targetUserDoc.data()?['email']) ?? '',
            'timestamp': FieldValue.serverTimestamp(),
            'status': 'pending',
          });

          ToastUtil.showToast("Đã gửi yêu cầu theo dõi.");

          // Gửi Noti Request (Dùng Service)
          NotificationService.sendNotificationToUser(
              targetUserId: targetUserId,
              type: 'follow_request'
          );
        }
      } else {
        // PUBLIC: FOLLOW NGAY
        await FirebaseFirestore.instance.runTransaction((transaction) async {
          final targetUserDoc = await transaction.get(targetUserRef);
          int targetFollowerCount = (targetUserDoc.data() as Map<String, dynamic>?)?['followerCount'] ?? 0;
          transaction.update(currentUserRef, {'friends': FieldValue.arrayUnion([targetUserId])});
          transaction.update(targetUserRef, {
            'followerCount': targetFollowerCount + 1,
            'followers': FieldValue.arrayUnion([currentUserId])
          });
        });

        ToastUtil.showToast("Đã theo dõi");

        // Gửi Noti Follow (Dùng Service)
        NotificationService.sendNotificationToUser(
            targetUserId: targetUserId,
            type: 'follow'
        );
      }
    } catch (e) {
      print("Lỗi toggleFollow: $e");
      ToastUtil.showErrorToast('Lỗi: ${e.toString()}');
    }
  }

  // --- LOGIC HANDLE REQUEST ---
  Future<void> handleRequest(BuildContext context, String requestId, String senderId, bool accept) async {
    if (currentUserId == null) return;

    final requestRef = FirebaseFirestore.instance.collection('followrequests').doc(requestId);
    final currentUserRef = FirebaseFirestore.instance.collection('users').doc(currentUserId);
    final senderUserRef = FirebaseFirestore.instance.collection('users').doc(senderId);

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final requestDoc = await transaction.get(requestRef);
        if (!requestDoc.exists || requestDoc['status'] != 'pending') return;

        transaction.delete(requestRef);

        if (accept) {
          final currentUserDoc = await transaction.get(currentUserRef);
          int currentFollowerCount = (currentUserDoc.data() as Map<String, dynamic>?)?['followerCount'] ?? 0;

          transaction.update(senderUserRef, {'friends': FieldValue.arrayUnion([currentUserId])});
          transaction.update(currentUserRef, {
            'followerCount': currentFollowerCount + 1,
            'followers': FieldValue.arrayUnion([senderId])
          });

          // Gửi Noti đã chấp nhận (Dùng Service)
          NotificationService.sendNotificationToUser(
              targetUserId: senderId,
              type: 'follow'
          );
        }
      });

      ToastUtil.showToast(accept ? "Đã xác nhận yêu cầu." : "Đã hủy yêu cầu.");

    } catch (e) {
      print("Lỗi handleRequest: $e");
      ToastUtil.showErrorToast('Lỗi: ${e.toString()}');
    }
  }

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