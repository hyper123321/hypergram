// messages/controllers/chat_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/chat_model.dart';

class ChatController {
  final String chatRoomId;
  final String receiverId;

  late DatabaseReference _messagesRef;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Controller cho ô nhập liệu
  final TextEditingController messageController = TextEditingController();

  ChatController({
    required this.chatRoomId,
    required this.receiverId,
  }) {
    _initDatabase();
  }

  String get currentUserId => _auth.currentUser?.uid ?? '';

  void _initDatabase() {
    // Khởi tạo tham chiếu đến phòng chat cụ thể
    _messagesRef = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: 'https://hypergram-141104-default-rtdb.asia-southeast1.firebasedatabase.app',
    ).ref('chat_rooms/$chatRoomId');
  }

  // Stream lắng nghe tin nhắn
  Stream<DatabaseEvent> get messagesStream {
    // Sắp xếp theo timestamp để tin nhắn luôn đúng thứ tự
    return _messagesRef.orderByChild('timestamp').onValue;
  }

  // Gửi tin nhắn
  Future<void> sendMessage() async {
    final text = messageController.text.trim();
    if (text.isEmpty) return;

    // Xóa ô nhập liệu ngay lập tức để trải nghiệm mượt mà
    messageController.clear();

    try {
      final timestamp = ServerValue.timestamp; // Lấy giờ server

      // Đẩy dữ liệu lên
      await _messagesRef.push().set({
        'senderId': currentUserId,
        'receiverId': receiverId,
        'text': text,
        'timestamp': timestamp,
      });

      // TODO: Có thể thêm logic gửi thông báo (Notification) cho người nhận tại đây nếu muốn

    } catch (e) {
      print("Lỗi gửi tin nhắn: $e");
      // Có thể khôi phục lại text nếu gửi lỗi (tùy chọn)
    }
  }

  // Xử lý dữ liệu raw từ Firebase thành List<ChatMessage>
  List<ChatMessage> parseMessages(DataSnapshot snapshot) {
    if (snapshot.value == null) return [];

    try {
      // Dữ liệu từ Realtime DB trả về dạng Map<Key, Value>
      // Cần ép kiểu về Map<dynamic, dynamic> rồi xử lý
      final data = snapshot.value as Map<dynamic, dynamic>;

      final List<ChatMessage> messages = [];

      data.forEach((key, value) {
        final msgMap = value as Map<dynamic, dynamic>;
        messages.add(ChatMessage.fromMap(msgMap));
      });

      // Sắp xếp giảm dần (Mới nhất lên đầu) để phù hợp với ListView(reverse: true)
      messages.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      return messages;
    } catch (e) {
      print("Lỗi parse tin nhắn: $e");
      return [];
    }
  }

  void dispose() {
    messageController.dispose();
  }
}