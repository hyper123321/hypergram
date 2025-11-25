// messages/views/messages_view.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '/services/localization/applocalizations.dart';

import '../controllers/messages_controller.dart';
import '../models/messages_model.dart';

class NhanTinPage extends StatefulWidget {
  const NhanTinPage({Key? key}) : super(key: key);

  @override
  State<NhanTinPage> createState() => _NhanTinPageState();
}

class _NhanTinPageState extends State<NhanTinPage> {
  late MessagesController _controller;

  @override
  void initState() {
    super.initState();
    _controller = MessagesController();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // Đồng bộ style với các trang khác
    final localizations = AppLocalizations.of(context);
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color searchBarColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          // --- STYLE APPBAR ĐỒNG BỘ ---
          title: const Text(
            "Tin nhắn", // Hoặc dùng localizations.translate('messages')
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0),
          ),
          centerTitle: true,
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          elevation: 1.0,

          // Nút Tìm kiếm
          actions: [
            IconButton(
              icon: const Icon(Icons.search, size: 28.0),
              onPressed: () => _controller.navigateToMessageSearch(context),
              tooltip: localizations.translate('search'),
            ),
          ],

          // --- TAB BAR ---
          bottom: TabBar(
            labelColor: colorScheme.primary,
            unselectedLabelColor: Colors.grey,
            indicatorColor: colorScheme.primary,
            indicatorWeight: 3.0,
            // Style chữ Tab giống các trang khác
            labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.0),
            tabs: const [
              Tab(text: "Đoạn chat"),
              Tab(text: "Mọi người"),
            ],
          ),
        ),

        body: TabBarView(
          children: [
            // TAB 1: ĐOẠN CHAT (Hiện tại dùng danh sách bạn bè làm placeholder)
            _buildChatListStream(),

            // TAB 2: MỌI NGƯỜI (Danh sách bạn bè)
            _buildPeopleListStream(),
          ],
        ),
      ),
    );
  }

  // --- TAB 1: DANH SÁCH ĐOẠN CHAT ---
  Widget _buildChatListStream() {
    return StreamBuilder<QuerySnapshot>(
      stream: _controller.getFriendsListStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.chat_bubble_outline, size: 60, color: Colors.grey),
                SizedBox(height: 16),
                Text("Chưa có cuộc trò chuyện nào", style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }

        final friendDocs = snapshot.data!.docs;
        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          itemCount: friendDocs.length,
          itemBuilder: (context, index) {
            final friendId = friendDocs[index].id;
            return _FriendTile(
              friendId: friendId,
              controller: _controller,
              isChatItem: true,
            );
          },
        );
      },
    );
  }

  // --- TAB 2: MỌI NGƯỜI ---
  Widget _buildPeopleListStream() {
    return StreamBuilder<QuerySnapshot>(
      stream: _controller.getFriendsListStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text("Chưa có bạn bè nào."));
        }

        final friendDocs = snapshot.data!.docs;
        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          itemCount: friendDocs.length,
          itemBuilder: (context, index) {
            final friendId = friendDocs[index].id;
            return _FriendTile(
              friendId: friendId,
              controller: _controller,
              isChatItem: false,
            );
          },
        );
      },
    );
  }
}

// --- WIDGET CON: ITEM BẠN BÈ ---
class _FriendTile extends StatelessWidget {
  final String friendId;
  final MessagesController controller;
  final bool isChatItem;

  const _FriendTile({
    Key? key,
    required this.friendId,
    required this.controller,
    required this.isChatItem,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<MessageFriendModel?>(
      future: controller.getUserDetail(friendId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }
        if (!snapshot.hasData || snapshot.data == null) {
          return const SizedBox.shrink();
        }

        final friend = snapshot.data!;

        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
          leading: Stack(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                backgroundImage: (friend.avatarUrl.isNotEmpty)
                    ? NetworkImage(friend.avatarUrl)
                    : null,
                child: (friend.avatarUrl.isEmpty)
                    ? Text(friend.username.isNotEmpty ? friend.username[0].toUpperCase() : '?',
                    style: TextStyle(fontSize: 20, color: Theme.of(context).colorScheme.onPrimaryContainer))
                    : null,
              ),
              if (!isChatItem)
                Positioned(
                  bottom: 0, right: 0,
                  child: Container(
                    width: 14, height: 14,
                    decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2)
                    ),
                  ),
                )
            ],
          ),
          title: Text(
              friend.username,
              style: TextStyle(fontWeight: isChatItem ? FontWeight.w500 : FontWeight.bold, fontSize: 16)
          ),
          subtitle: isChatItem
              ? const Text("Nhấn để bắt đầu trò chuyện", style: TextStyle(color: Colors.grey, fontSize: 13))
              : Text(friend.email, style: const TextStyle(fontSize: 12)),
          trailing: isChatItem
              ? null
              : const Icon(Icons.message_rounded, size: 20, color: Colors.grey),
          onTap: () => controller.navigateToChat(context, friend),
        );
      },
    );
  }
}