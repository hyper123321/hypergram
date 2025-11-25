// messages/models/chat_model.dart
import 'package:intl/intl.dart'; // Để format giờ

class ChatMessage {
  final String senderId;
  final String receiverId;
  final String text;
  final int timestamp;

  ChatMessage({
    required this.senderId,
    required this.receiverId,
    required this.text,
    required this.timestamp,
  });

  // Factory để tạo từ Map (khi lấy từ Realtime Database)
  factory ChatMessage.fromMap(Map<dynamic, dynamic> map) {
    return ChatMessage(
      senderId: map['senderId'] ?? '',
      receiverId: map['receiverId'] ?? '',
      text: map['text'] ?? '',
      timestamp: map['timestamp'] ?? 0,
    );
  }

  // Chuyển thành Map để đẩy lên Database
  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'receiverId': receiverId,
      'text': text,
      'timestamp': timestamp,
    };
  }

  // Hàm format giờ hiển thị (VD: 10:30 PM)
  String get formattedTime {
    if (timestamp == 0) return '';
    var date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return DateFormat('hh:mm a').format(date);
  }
}