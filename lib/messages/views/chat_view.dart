// messages/views/chat_view.dart
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
// import 'package:provider/provider.dart'; // Không cần thiết nếu không dùng Provider ở đây

import '../controllers/chat_controller.dart';
import '../models/chat_model.dart';

// Widget Wrapper để cung cấp tham số
class ChatPage extends StatelessWidget {
  final String chatRoomId;
  final String receiverName;
  final String receiverId;

  const ChatPage({
    Key? key,
    required this.chatRoomId,
    required this.receiverName,
    required this.receiverId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return _ChatView(
      chatRoomId: chatRoomId,
      receiverName: receiverName,
      receiverId: receiverId,
    );
  }
}

class _ChatView extends StatefulWidget {
  final String chatRoomId;
  final String receiverName;
  final String receiverId;

  const _ChatView({
    Key? key,
    required this.chatRoomId,
    required this.receiverName,
    required this.receiverId,
  }) : super(key: key);

  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  late ChatController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ChatController(
      chatRoomId: widget.chatRoomId,
      receiverId: widget.receiverId,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // Màu bong bóng chat
    final myBubbleColor = Colors.blue[600];
    final otherBubbleColor = Colors.grey[300];
    final myTextColor = Colors.white;
    final otherTextColor = Colors.black87;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.receiverName,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1,
      ),
      body: Column(
        children: [
          // 1. DANH SÁCH TIN NHẮN
          Expanded(
            child: StreamBuilder<DatabaseEvent>(
              stream: _controller.messagesStream,
              builder: (context, snapshot) {
                // Loading
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                // Error
                if (snapshot.hasError) {
                  return const Center(child: Text("Lỗi tải tin nhắn."));
                }

                // --- SỬA LỖI TẠI ĐÂY: Kiểm tra hasData trước ---
                if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
                  return Center(
                    child: Text(
                      "Hãy gửi tin nhắn đầu tiên!",
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  );
                }

                // Parse Data (Dùng dấu ! vì đã check hasData ở trên)
                final messages = _controller.parseMessages(snapshot.data!.snapshot);
                // -----------------------------------------------

                if (messages.isEmpty) {
                  return Center(
                    child: Text(
                      "Hãy gửi tin nhắn đầu tiên!",
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  );
                }

                // List View
                return ListView.builder(
                  reverse: true, // Đảo ngược: Tin mới nhất ở dưới cùng
                  itemCount: messages.length,
                  padding: const EdgeInsets.all(10),
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final bool isMe = msg.senderId == _controller.currentUserId;

                    return _buildMessageBubble(
                        msg,
                        isMe,
                        isMe ? myBubbleColor : otherBubbleColor,
                        isMe ? myTextColor : otherTextColor
                    );
                  },
                );
              },
            ),
          ),

          // 2. KHUNG NHẬP LIỆU
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              boxShadow: [
                BoxShadow(
                  offset: const Offset(0, -1),
                  blurRadius: 2,
                  color: Colors.black.withOpacity(0.05),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller.messageController,
                      decoration: InputDecoration(
                        hintText: "Nhập tin nhắn...",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        // fillColor: Colors.grey[200],
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      ),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _controller.sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: colorScheme.primary,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white, size: 20),
                      onPressed: () => _controller.sendMessage(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(
      ChatMessage msg, bool isMe, Color? bubbleColor, Color textColor) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12),
            bottomLeft: isMe ? const Radius.circular(12) : Radius.zero,
            bottomRight: isMe ? Radius.zero : const Radius.circular(12),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              msg.text,
              style: TextStyle(
                color: textColor,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4),
            // Hiển thị giờ
            Text(
              msg.formattedTime,
              style: TextStyle(
                color: textColor.withOpacity(0.7),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}