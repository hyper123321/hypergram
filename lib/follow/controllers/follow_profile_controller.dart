// follow_profile_controller.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/services/localization/applocalizations.dart';
import '/services/utils/toastutil.dart';
import '/user/views/login_view.dart';
import '/user/views/register_view.dart';

class FollowProfileController {
  final String targetUserId; // ID của người mình đang xem

  FollowProfileController(this.targetUserId);

  // 1. AUTH & CURRENT USER INFO
  String? get currentUserId => FirebaseAuth.instance.currentUser?.uid;
  String? get currentUserEmail => FirebaseAuth.instance.currentUser?.email;
  String _currentUserDisplayName = "Ai đó";

  // Lấy tên người dùng hiện tại để gửi thông báo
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

  // 2. CÁC STREAMS

  // Stream thông tin của Target User
  Stream<DocumentSnapshot<Map<String, dynamic>>> getTargetProfileStream() {
    return FirebaseFirestore.instance.collection('users').doc(targetUserId).snapshots();
  }

  // Stream thông tin của Mình (để check following)
  Stream<DocumentSnapshot> getCurrentUserStream() {
    if (currentUserId == null) return const Stream.empty();
    return FirebaseFirestore.instance.collection('users').doc(currentUserId).snapshots();
  }

  // Stream trạng thái yêu cầu follow (Pending)
  Stream<QuerySnapshot> getPendingRequestStream() {
    if (currentUserId == null) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('followrequests')
        .where('senderId', isEqualTo: currentUserId)
        .where('receiverId', isEqualTo: targetUserId)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  // Stream bài viết
  Stream<QuerySnapshot<Map<String, dynamic>>> getTargetPostsStream(bool amIFollowing) {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance
        .collection('posts')
        .where('userId', isEqualTo: targetUserId)
        .orderBy('createdAt', descending: true);

    if (amIFollowing) {
      // Nếu đã follow, lấy Public và Followers
      query = query.where('privacy', whereIn: ['public', 'followers']);
    } else {
      // Nếu chưa follow, chỉ lấy Public
      query = query.where('privacy', isEqualTo: 'public');
    }
    return query.snapshots();
  }

  // 3. LOGIC NGHIỆP VỤ

  Future<void> _sendNotification(String type) async {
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

  Future<void> toggleFollow(BuildContext context, String targetAccountType, bool amIFollowingThisPerson) async {
    final localizations = AppLocalizations.of(context);

    if (currentUserId == null) {
      showLoginRequiredSheet(context);
      return;
    }

    final currentUserRef = FirebaseFirestore.instance.collection('users').doc(currentUserId);
    final targetUserRef = FirebaseFirestore.instance.collection('users').doc(targetUserId);
    final isPrivate = targetAccountType == 'private';

    final pendingRequestQuery = FirebaseFirestore.instance.collection('followrequests')
        .where('senderId', isEqualTo: currentUserId)
        .where('receiverId', isEqualTo: targetUserId)
        .where('status', isEqualTo: 'pending');

    try {
      if (amIFollowingThisPerson) {
        // UNFOLLOW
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
        // PRIVATE ACCOUNT
        final existingReq = await pendingRequestQuery.get();
        if (existingReq.docs.isNotEmpty) {
          // Hủy yêu cầu
          await FirebaseFirestore.instance.runTransaction((transaction) async {
            transaction.delete(existingReq.docs.first.reference);
          });
          ToastUtil.showToast("Đã hủy yêu cầu theo dõi.");
        } else {
          // Gửi yêu cầu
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
          _sendNotification('follow_request');
        }
      } else {
        // PUBLIC ACCOUNT - FOLLOW NGAY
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
        _sendNotification('follow');
      }
    } catch (e) {
      print("Lỗi toggleFollow: $e");
      ToastUtil.showErrorToast('Lỗi: ${e.toString()}');
    }
  }

  // 4. UI HELPERS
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