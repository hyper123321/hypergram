// messages/controllers/chat_controller.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:intl/intl.dart';
import '/services/utils/toastutil.dart';
import '../models/chat_model.dart';
import 'package:hypergram/services/notification_service.dart'; // Import Service

class ChatController {
  final String chatRoomId;
  final String receiverId;

  late DatabaseReference _messagesRef;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final TextEditingController messageController = TextEditingController();

  // Cấu hình Cloudinary
  final String _cloudName = 'dhldfvbe6';
  final String _uploadPreset = 'messageimages';

  ChatController({required this.chatRoomId, required this.receiverId}) {
    _initDatabase();
  }

  String get currentUserId => _auth.currentUser?.uid ?? '';

  void _initDatabase() {
    _messagesRef = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: 'https://hypergram-141104-default-rtdb.asia-southeast1.firebasedatabase.app',
    ).ref('chat_rooms/$chatRoomId');
  }

  Stream<DatabaseEvent> get messagesStream => _messagesRef.orderByChild('timestamp').onValue;

  bool isSameDay(int timestamp1, int timestamp2) {
    final date1 = DateTime.fromMillisecondsSinceEpoch(timestamp1);
    final date2 = DateTime.fromMillisecondsSinceEpoch(timestamp2);
    return date1.year == date2.year && date1.month == date2.month && date1.day == date2.day;
  }

  String formatDateLabel(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final messageDate = DateTime(date.year, date.month, date.day);

    if (messageDate == today) return "Hôm nay";
    if (messageDate == yesterday) return "Hôm qua";
    return "Ngày ${date.day} tháng ${date.month}";
  }

  // --- LOGIC ĐÁNH DẤU ĐÃ XEM ---
  void markMessagesAsSeen() {
    _messagesRef.orderByChild('timestamp').limitToLast(20).get().then((snapshot) {
      if (snapshot.value == null) return;

      Map<dynamic, dynamic> map = snapshot.value as Map<dynamic, dynamic>;
      map.forEach((key, value) {
        if (value['senderId'] == receiverId && (value['isSeen'] == false || value['isSeen'] == null)) {
          _messagesRef.child(key).update({'isSeen': true});
        }
      });
    });

    // Cập nhật trạng thái 'đã xem' và reset unread count trong Firestore
    _firestore.collection('users').doc(currentUserId).update({
      'saved_chats.$receiverId.isSeen': true,
      'saved_chats.$receiverId.unreadCount': 0,
    }).catchError((e) {
      // Bỏ qua lỗi nếu đường dẫn chưa tồn tại
    });
  }

  // --- HELPER: CẬP NHẬT 'saved_chats' TRONG FIRESTORE ---
  Future<void> _updateSavedChats(String messageContent, bool isImage) async {
    final String lastMessage = isImage ? '[Hình ảnh]' : messageContent;

    // Cập nhật cho người gửi (dùng set + merge để tạo hoặc ghi đè)
    _firestore.collection('users').doc(currentUserId).set({
      'saved_chats': {
        receiverId: {
          'peerId': receiverId,
          'lastMessage': lastMessage,
          'timestamp': FieldValue.serverTimestamp(),
          'isSeen': true,
          'unreadCount': 0,
        }
      }
    }, SetOptions(merge: true));

    // Cập nhật cho người nhận (dùng update + catchError để xử lý increment)
    final receiverRef = _firestore.collection('users').doc(receiverId);
    await receiverRef.update({
      'saved_chats.$currentUserId.peerId': currentUserId,
      'saved_chats.$currentUserId.lastMessage': lastMessage,
      'saved_chats.$currentUserId.timestamp': FieldValue.serverTimestamp(),
      'saved_chats.$currentUserId.isSeen': false,
      'saved_chats.$currentUserId.unreadCount': FieldValue.increment(1),
    }).catchError((e) {
      // Nếu đường dẫn chưa tồn tại, tạo mới bằng set + merge
      receiverRef.set({
        'saved_chats': {
          currentUserId: {
            'peerId': currentUserId,
            'lastMessage': lastMessage,
            'timestamp': FieldValue.serverTimestamp(),
            'isSeen': false,
            'unreadCount': 1,
          }
        }
      }, SetOptions(merge: true));
    });
  }

  // --- 1. GỬI TEXT --
  Future<void> sendMessage() async {
    final text = messageController.text.trim();
    if (text.isEmpty) return;

    messageController.clear();

    try {
      await _messagesRef.push().set({
        'senderId': currentUserId,
        'receiverId': receiverId,
        'text': text,
        'type': 'text',
        'timestamp': ServerValue.timestamp,
        'isSeen': false,
      });

      await _updateSavedChats(text, false);

      NotificationService.sendNotificationToUser(
        targetUserId: receiverId,
        type: 'message',
        commentPreview: text,
      );

    } catch (e) {
      print("Lỗi gửi tin nhắn: $e");
      ToastUtil.showErrorToast("Gửi thất bại");
    }
  }

  // --- 2. GỬI ẢNH ---
  Future<void> sendImage(BuildContext context) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    try {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đang gửi ảnh...")));
      final cloudinary = CloudinaryPublic(_cloudName, _uploadPreset, cache: false);
      CloudinaryResponse response = await cloudinary.uploadFile(
        CloudinaryFile.fromFile(image.path, resourceType: CloudinaryResourceType.Image),
      );
      String imageUrl = response.secureUrl;

      await _messagesRef.push().set({
        'senderId': currentUserId,
        'receiverId': receiverId,
        'text': imageUrl,
        'type': 'image',
        'timestamp': ServerValue.timestamp,
        'isSeen': false,
      });

      await _updateSavedChats(imageUrl, true);

      NotificationService.sendNotificationToUser(
        targetUserId: receiverId,
        type: 'message',
        commentPreview: '[Hình ảnh]',
      );

    } catch (e) {
      print("Lỗi gửi ảnh: $e");
      if (context.mounted) {
        ToastUtil.showErrorToast("Lỗi gửi ảnh! Kiểm tra mạng.");
      }
    }
  }

  // --- 3. XÓA TIN NHẮN ---
  Future<void> unsendMessage(String key) async {
    await _messagesRef.child(key).remove();
  }

  Future<void> deleteForMe(String key) async {
    await _messagesRef.child(key).child('deletedBy').update({ currentUserId: true });
  }

  // --- 4. BLOCK / UNBLOCK ---
  Future<void> toggleBlockStatus(bool isBlocked) async {
    final userRef = _firestore.collection('users').doc(currentUserId);
    if (isBlocked) {
      await userRef.update({'blockedUsers': FieldValue.arrayRemove([receiverId])});
    } else {
      await userRef.update({'blockedUsers': FieldValue.arrayUnion([receiverId])});
    }
  }

  Stream<DocumentSnapshot> get myUserStream => _firestore.collection('users').doc(currentUserId).snapshots();
  Stream<DocumentSnapshot> get otherUserStream => _firestore.collection('users').doc(receiverId).snapshots();

  void dispose() {
    messageController.dispose();
  }
}
