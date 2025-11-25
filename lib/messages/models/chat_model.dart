// messages/models/chat_model.dart
import 'package:intl/intl.dart';

class ChatMessage {
  final String? key;
  final String senderId;
  final String receiverId;
  final String text;
  final String type;
  final int timestamp;
  final Map<dynamic, dynamic>? deletedBy;
  final bool isSeen; // THÊM TRƯỜNG NÀY

  ChatMessage({
    this.key,
    required this.senderId,
    required this.receiverId,
    required this.text,
    required this.type,
    required this.timestamp,
    this.deletedBy,
    this.isSeen = false, // Mặc định chưa xem
  });

  factory ChatMessage.fromMap(String key, Map<dynamic, dynamic> map) {
    return ChatMessage(
      key: key,
      senderId: map['senderId'] ?? '',
      receiverId: map['receiverId'] ?? '',
      text: map['text'] ?? '',
      type: map['type'] ?? 'text',
      timestamp: map['timestamp'] ?? 0,
      deletedBy: map['deletedBy'],
      isSeen: map['isSeen'] ?? false, // Đọc trạng thái
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'receiverId': receiverId,
      'text': text,
      'type': type,
      'timestamp': timestamp,
      'isSeen': isSeen,
    };
  }

  String get formattedTime {
    if (timestamp == 0) return '';
    var date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return DateFormat('hh:mm a').format(date);
  }

  bool isDeletedBy(String userId) {
    if (deletedBy == null) return false;
    return deletedBy!.containsKey(userId);
  }
}