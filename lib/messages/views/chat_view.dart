// messages/views/chat_view.dart
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/services/localization/applocalizations.dart'; // Import Localization

import '../controllers/chat_controller.dart';
import '../models/chat_model.dart';

class ChatPage extends StatefulWidget {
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
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late ChatController _controller;
  String? _receiverAvatarUrl; // Lưu avatar người nhận để hiển thị trạng thái "Đã xem"

  @override
  void initState() {
    super.initState();
    _controller = ChatController(
      chatRoomId: widget.chatRoomId,
      receiverId: widget.receiverId,
    );

    // Gọi hàm đánh dấu đã xem
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.markMessagesAsSeen();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // --- MENU 1: TÙY CHỌN TIN NHẮN (Xóa/Thu hồi) ---
  void _showMessageOptions(BuildContext context, String key, bool isMe) {
    final theme = Theme.of(context);
    final isLightMode = theme.brightness == Brightness.light;
    final sheetColor = isLightMode ? Colors.white : Colors.grey[850];
    final itemColor = isLightMode ? Colors.grey[100] : Colors.grey[800];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return SafeArea(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: sheetColor,
              borderRadius: BorderRadius.circular(16.0),
            ),
            child: Wrap(
              children: [
                if (isMe)
                  ListTile(
                    leading: const Icon(Icons.undo, color: Colors.redAccent),
                    title: const Text('Thu hồi tin nhắn', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600)),
                    onTap: () async {
                      Navigator.pop(context);
                      final prefs = await SharedPreferences.getInstance();
                      final bool shouldShow = prefs.getBool('showUnsendConfirmation') ?? true;
                      if (shouldShow) {
                        _showUnsendConfirmationSheet(context, key);
                      } else {
                        _controller.unsendMessage(key);
                      }
                    },
                  ),
                ListTile(
                  leading: Icon(Icons.delete_outline, color: Colors.orange.shade700),
                  title: Text('Xóa ở phía tôi', style: TextStyle(color: Colors.orange.shade700, fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(context);
                    _controller.deleteForMe(key);
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- SHEET XÁC NHẬN THU HỒI ---
  Future<void> _showUnsendConfirmationSheet(BuildContext context, String messageKey) async {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    bool doNotShowAgain = false;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).padding.bottom, left: 12, right: 12),
              child: Container(
                decoration: BoxDecoration(color: theme.cardColor, borderRadius: BorderRadius.circular(16.0)),
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Center(child: Text("Xác nhận thu hồi tin nhắn", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
                    const SizedBox(height: 12),
                    const Text(
                      "Khi thu hồi, tin nhắn này sẽ bị xóa ở cả phía bạn và mọi người trong cuộc trò chuyện.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () => setSheetState(() => doNotShowAgain = !doNotShowAgain),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Checkbox(value: doNotShowAgain, onChanged: (val) => setSheetState(() => doNotShowAgain = val ?? false)),
                          const Text("Không hiển thị lại nữa"),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), backgroundColor: colorScheme.surfaceVariant, foregroundColor: colorScheme.onSurfaceVariant, shape: const StadiumBorder(), elevation: 0), onPressed: () => Navigator.pop(sheetContext), child: const Text("Hủy", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)))),
                        const SizedBox(width: 16),
                        Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), backgroundColor: colorScheme.error, foregroundColor: colorScheme.onError, shape: const StadiumBorder(), elevation: 0), onPressed: () async {
                          if (doNotShowAgain) {
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setBool('showUnsendConfirmation', false);
                          }
                          Navigator.pop(sheetContext);
                          _controller.unsendMessage(messageKey);
                        }, child: const Text("Thu hồi", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)))),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // --- MENU 2: TÙY CHỌN CHAT (Chặn/Bỏ chặn) ---
  void _showChatOptions(BuildContext context, bool isBlockedByMe) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: Container(
             margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(16.0),
            ),
            child: Wrap(
              children: [
                ListTile(
                  leading: Icon(isBlockedByMe ? Icons.block_flipped : Icons.block, color: isBlockedByMe ? Colors.blue : Colors.redAccent),
                  title: Text(isBlockedByMe ? "Bỏ chặn người dùng" : "Chặn người dùng", style: TextStyle(color: isBlockedByMe ? Colors.blue : Colors.redAccent, fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(context);
                    _showBlockConfirmationSheet(context, isBlockedByMe);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- SHEET XÁC NHẬN CHẶN/BỎ CHẶN ---
  Future<void> _showBlockConfirmationSheet(BuildContext context, bool isBlocked) async {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final String title = isBlocked ? "Xác nhận bỏ chặn" : "Xác nhận chặn";
    final String message = isBlocked
        ? "Bạn có chắc chắn muốn bỏ chặn người dùng này không?"
        : "Bạn có chắc chắn muốn chặn người dùng này không? Họ sẽ không thể nhắn tin cho bạn nữa.";

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(sheetContext).padding.bottom,
              left: 12,
              right: 12,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(16.0),
            ),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 8),
                Text(message, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[600])),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), backgroundColor: colorScheme.surfaceVariant, foregroundColor: colorScheme.onSurfaceVariant, shape: const StadiumBorder(), elevation: 0), onPressed: () => Navigator.pop(sheetContext), child: const Text("Không", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)))),
                    const SizedBox(width: 16),
                    Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), backgroundColor: colorScheme.error, foregroundColor: colorScheme.onError, shape: const StadiumBorder(), elevation: 0), onPressed: () {
                      Navigator.pop(sheetContext);
                      _controller.toggleBlockStatus(isBlocked);
                    }, child: Text(isBlocked ? "Bỏ chặn" : "Chặn", style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)))),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: _controller.myUserStream,
      builder: (context, mySnapshot) {
        return StreamBuilder<DocumentSnapshot>(
          stream: _controller.otherUserStream,
          builder: (context, otherSnapshot) {

            bool isBlockedByMe = false;
            bool isBlockedByThem = false;
            String myAvatarUrl = "";

            if (mySnapshot.hasData && mySnapshot.data!.exists) {
              final myData = mySnapshot.data!.data() as Map<String, dynamic>;
              List<dynamic> list = myData['blockedUsers'] ?? [];
              if (list.contains(widget.receiverId)) isBlockedByMe = true;
              myAvatarUrl = myData['avatarUrl'] ?? "";
            }

            if (otherSnapshot.hasData && otherSnapshot.data!.exists) {
              final otherData = otherSnapshot.data!.data() as Map<String, dynamic>;
              List<dynamic> list = otherData['blockedUsers'] ?? [];
              if (list.contains(_controller.currentUserId)) isBlockedByThem = true;
              _receiverAvatarUrl = otherData['avatarUrl'];
            }

            return Scaffold(
              appBar: AppBar(
                title: Text(widget.receiverName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                centerTitle: true,
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                elevation: 1,
                actions: [
                  IconButton(icon: const Icon(Icons.more_vert), onPressed: () => _showChatOptions(context, isBlockedByMe)),
                ],
              ),
              body: Column(
                children: [
                  Expanded(
                    child: StreamBuilder<DatabaseEvent>(
                      stream: _controller.messagesStream,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            _controller.markMessagesAsSeen();
                          });
                        }

                        if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                          return const Center(child: Text("Hãy gửi tin nhắn đầu tiên!", style: TextStyle(color: Colors.grey)));
                        }

                        Map<dynamic, dynamic> map = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
                        List<ChatMessage> messages = [];

                        map.forEach((key, value) {
                          final msg = ChatMessage.fromMap(key, value as Map);
                          if (!msg.isDeletedBy(_controller.currentUserId)) {
                            messages.add(msg);
                          }
                        });

                        messages.sort((a, b) => b.timestamp.compareTo(a.timestamp));

                        return ListView.builder(
                          reverse: true,
                          itemCount: messages.length,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                          itemBuilder: (context, index) {
                            final msg = messages[index];
                            final bool isMe = msg.senderId == _controller.currentUserId;

                            bool showDateHeader = false;
                            if (index == messages.length - 1) {
                              showDateHeader = true;
                            } else {
                              final nextMsg = messages[index + 1];
                              if (!_controller.isSameDay(msg.timestamp, nextMsg.timestamp)) {
                                showDateHeader = true;
                              }
                            }

                            bool isLastMessageOfMine = false;
                            if (isMe) {
                              int myLatestIndex = messages.indexWhere((m) => m.senderId == _controller.currentUserId);
                              if (myLatestIndex == index) isLastMessageOfMine = true;
                            }

                            return Column(
                              children: [
                                if (showDateHeader)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                                    child: Center(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.grey[300]!.withOpacity(0.8),
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        child: Text(
                                          _controller.formatDateLabel(msg.timestamp),
                                          style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ),
                                  ),

                                _MessageBubble(
                                  message: msg,
                                  isMe: isMe,
                                  userAvatarUrl: isMe ? myAvatarUrl : (_receiverAvatarUrl ?? ""),
                                  onShowMenu: (key, isMe) => _showMessageOptions(context, key, isMe),
                                  showStatus: isLastMessageOfMine,
                                  receiverAvatarUrl: _receiverAvatarUrl,
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),

                  if (isBlockedByThem)
                    _buildBlockedNotice(context, "Người dùng này hiện không thể nhận tin nhắn.")
                  else if (isBlockedByMe)
                    _buildBlockedByMeNotice(context)
                  else
                    _buildInputArea(),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBlockedNotice(BuildContext context, String message) {
    return Container(width: double.infinity, padding: const EdgeInsets.all(24), color: Colors.grey[200], child: Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)));
  }

  Widget _buildBlockedByMeNotice(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(padding: const EdgeInsets.all(20.0), decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(20.0)), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: const Offset(0, -2))]), child: Column(mainAxisSize: MainAxisSize.min, children: [Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16), decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(2))), const Text("Bạn đã chặn người dùng này", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), const SizedBox(height: 8), Text("Bạn cần bỏ chặn để gửi tin nhắn.", style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7), fontSize: 14), textAlign: TextAlign.center), const SizedBox(height: 24), Row(children: [Expanded(child: ElevatedButton(onPressed: () => Navigator.pop(context), style: ElevatedButton.styleFrom(backgroundColor: colorScheme.surfaceVariant, foregroundColor: colorScheme.onSurfaceVariant, elevation: 0, minimumSize: const Size(0, 40), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))), child: const Text("Quay lại", style: TextStyle(fontWeight: FontWeight.w600)))), const SizedBox(width: 12), Expanded(child: ElevatedButton(onPressed: () => _controller.toggleBlockStatus(true), style: ElevatedButton.styleFrom(backgroundColor: colorScheme.primary, foregroundColor: colorScheme.onPrimary, elevation: 0, minimumSize: const Size(0, 40), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))), child: const Text("Bỏ chặn", style: TextStyle(fontWeight: FontWeight.w600))))])]));
  }

  Widget _buildInputArea() {
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final inputFillColor = isLightMode ? Colors.grey[100] : Colors.grey[800];
    return Container(padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0), decoration: BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0,-2))]), child: SafeArea(child: Row(children: [IconButton(icon: const Icon(Icons.image, color: Colors.blue), onPressed: () => _controller.sendImage(context)), Expanded(child: TextField(controller: _controller.messageController, decoration: InputDecoration(hintText: "Nhập tin nhắn...", border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none), filled: true, fillColor: inputFillColor, contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10), isDense: true), textInputAction: TextInputAction.send, onSubmitted: (_) => _controller.sendMessage())), IconButton(icon: const Icon(Icons.send, color: Colors.blue), onPressed: () => _controller.sendMessage())])));
  }
}

// --- WIDGET BONG BÓNG CHAT (ĐÃ CẬP NHẬT) ---
class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMe;
  final String userAvatarUrl;
  final Function(String key, bool isMe) onShowMenu;
  final bool showStatus;
  final String? receiverAvatarUrl;

  const _MessageBubble({
    Key? key,
    required this.message,
    required this.isMe,
    required this.userAvatarUrl,
    required this.onShowMenu,
    this.showStatus = false,
    this.receiverAvatarUrl,
  }) : super(key: key);

  String _formatTime(BuildContext context, int timestamp) {
    if (timestamp == 0) return '';
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final is24HourFormat = MediaQuery.of(context).alwaysUse24HourFormat;
    final locale = Localizations.localeOf(context).toString();
    if (is24HourFormat) { return DateFormat.Hm(locale).format(date); } else { return DateFormat.jm(locale).format(date); }
  }

  @override
  Widget build(BuildContext context) {
    final isLightMode = Theme.of(context).brightness == Brightness.light;

    final myBubbleColor = Colors.blue[600];
    final otherBubbleColor = isLightMode ? Colors.grey[200] : Colors.grey[800];
    final myTextColor = Colors.white;
    final otherTextColor = isLightMode ? Colors.black87 : Colors.white;
    final timeColor = Colors.grey;

    Widget content;
    if (message.type == 'image') {
      content = GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => Scaffold(
                backgroundColor: Colors.black,
                appBar: AppBar(backgroundColor: Colors.black, iconTheme: const IconThemeData(color: Colors.white)),
                body: Center(child: CachedNetworkImage(imageUrl: message.text)),
              ),
            ),
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: CachedNetworkImage(
            imageUrl: message.text,
            height: 200, width: 200,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              color: Colors.grey[300], width: 200, height: 200,
              child: const Center(child: CircularProgressIndicator()),
            ),
            errorWidget: (context, url, error) => const Icon(Icons.error),
          ),
        ),
      );
    } else {
      // Sử dụng SelectableText để cho phép copy
      content = SelectableText(
        message.text,
        style: TextStyle(color: isMe ? myTextColor : otherTextColor, fontSize: 16),
      );
    }

    Widget avatarWidget = CircleAvatar(
      radius: 16,
      backgroundColor: Colors.grey[300],
      backgroundImage: userAvatarUrl.isNotEmpty ? NetworkImage(userAvatarUrl) : null,
      child: userAvatarUrl.isEmpty ? const Icon(Icons.person, size: 20, color: Colors.grey) : null,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
            child: Text(
              _formatTime(context, message.timestamp),
              style: TextStyle(fontSize: 12, color: timeColor),
            ),
          ),
          Row(
            mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // "More" button on the left for sent messages
              if (isMe && message.key != null)
                SizedBox(
                  width: 36,
                  height: 36,
                  child: IconButton(
                    icon: const Icon(Icons.more_horiz),
                    iconSize: 20,
                    color: Colors.grey,
                    padding: EdgeInsets.zero,
                    onPressed: () => onShowMenu(message.key!, isMe),
                  ),
                ),

              // Avatar on the left for received messages
              if (!isMe) ...[
                avatarWidget,
                const SizedBox(width: 8),
              ],

              // The message bubble itself
              Container(
                padding: const EdgeInsets.all(12),
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.65),
                decoration: BoxDecoration(
                  color: isMe ? myBubbleColor : otherBubbleColor,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(18),
                    topRight: const Radius.circular(18),
                    bottomLeft: isMe ? const Radius.circular(18) : Radius.zero,
                    bottomRight: isMe ? Radius.zero : const Radius.circular(18),
                  ),
                ),
                child: content,
              ),

              // "More" button on the right for received messages
              if (!isMe && message.key != null)
                SizedBox(
                  width: 36,
                  height: 36,
                  child: IconButton(
                    icon: const Icon(Icons.more_horiz),
                    iconSize: 20,
                    color: Colors.grey,
                    padding: EdgeInsets.zero,
                    onPressed: () => onShowMenu(message.key!, isMe),
                  ),
                ),

              // Avatar on the right for sent messages
              if (isMe) ...[
                const SizedBox(width: 8),
                avatarWidget,
              ],
            ],
          ),
          if (isMe && showStatus)
            Padding(
              padding: const EdgeInsets.only(top: 4.0, right: 44.0),
              child: message.isSeen
                  ? CircleAvatar(
                      radius: 8,
                      backgroundColor: Colors.grey[200],
                      backgroundImage: (receiverAvatarUrl != null && receiverAvatarUrl!.isNotEmpty)
                          ? NetworkImage(receiverAvatarUrl!)
                          : null,
                      child: (receiverAvatarUrl == null || receiverAvatarUrl!.isEmpty)
                          ? const Icon(Icons.person, size: 10)
                          : null,
                    )
                  : Container(
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.grey),
                      padding: const EdgeInsets.all(2),
                      child: const Icon(Icons.check, size: 10, color: Colors.white),
                    ),
            ),
        ],
      ),
    );
  }
}
