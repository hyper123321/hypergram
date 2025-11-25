// messages/views/messages_view.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '/services/localization/applocalizations.dart';

import '../controllers/messages_controller.dart';
import '../models/messages_model.dart';

class NhanTinPage extends StatefulWidget {
  const NhanTinPage({Key? key}) : super(key: key);

  @override
  State<NhanTinPage> createState() => _NhanTinPageState();
}

class _NhanTinPageState extends State<NhanTinPage> with TickerProviderStateMixin {
  late MessagesController _controller;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _controller = MessagesController();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Tin nhắn", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
        actions: [
          IconButton(
            icon: const Icon(Icons.search, size: 28.0),
            onPressed: () => _controller.navigateToMessageSearch(context),
            tooltip: localizations.translate('search'),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildCustomTabBar(context, colorScheme),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _ChatsTab(controller: _controller),
                _PeopleTab(controller: _controller),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomTabBar(BuildContext context, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(2.0),
      decoration: BoxDecoration(
        color: colorScheme.surfaceVariant.withOpacity(0.7),
        borderRadius: BorderRadius.circular(30.0),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      height: 50,
      child: LayoutBuilder(builder: (context, constraints) {
        final double tabWidth = (constraints.maxWidth - 4.0) / 2;
        return Stack(
          children: [
            AnimatedPositioned(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              left: tabWidth * _tabController.index,
              top: 0,
              bottom: 0,
              child: Container(
                width: tabWidth,
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  borderRadius: BorderRadius.circular(30.0),
                ),
              ),
            ),
            Row(
              children: [
                _buildAnimatedTabItem(context, "Đoạn chat", 0),
                _buildAnimatedTabItem(context, "Mọi người", 1),
              ],
            ),
          ],
        );
      }),
    );
  }

  Widget _buildAnimatedTabItem(BuildContext context, String text, int index) {
    return Expanded(
      child: GestureDetector(
        onTap: () => _tabController.animateTo(index),
        child: Container(
          color: Colors.transparent,
          alignment: Alignment.center,
          child: Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14.0,
              color: _tabController.index == index
                  ? Theme.of(context).colorScheme.onPrimary
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}


// --- TAB 1: ĐOẠN CHAT (Lấy từ Firestore) ---
class _ChatsTab extends StatelessWidget {
  final MessagesController controller;
  const _ChatsTab({required this.controller});

  Future<void> _handleRefresh() async {
    await Future.delayed(const Duration(seconds: 1));
  }

  String _formatChatTimestamp(BuildContext context, Timestamp? timestamp) {
    if (timestamp == null) return '';
    final now = DateTime.now();
    final messageDate = timestamp.toDate();

    final startOfToday = DateTime(now.year, now.month, now.day);
    final startOfYesterday = startOfToday.subtract(const Duration(days: 1));

    if (messageDate.isAfter(startOfToday)) {
      final is24HourFormat = MediaQuery.of(context).alwaysUse24HourFormat;
      return is24HourFormat ? DateFormat.Hm('vi_VN').format(messageDate) : DateFormat.jm('vi_VN').format(messageDate);
    } else if (messageDate.isAfter(startOfYesterday)) {
      return 'Hôm qua';
    } else if (now.difference(messageDate).inDays < 7) {
      return DateFormat.E('vi_VN').format(messageDate); // e.g., "Th 2"
    } else {
      return DateFormat('dd/MM').format(messageDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (controller.currentUserId == null) {
      return const Center(child: Text("Vui lòng đăng nhập để xem tin nhắn."));
    }
    
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(controller.currentUserId).snapshots(),
      builder: (context, snapshot) {
        Widget emptyView(String message) {
          return RefreshIndicator(
            onRefresh: _handleRefresh,
            child: Stack(
              children: <Widget>[
                ListView(),
                Center(child: Text(message, style: const TextStyle(color: Colors.grey))),
              ],
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || !snapshot.data!.exists || snapshot.data!.data() == null) {
          return emptyView("Chưa có cuộc trò chuyện nào.");
        }

        final userData = snapshot.data!.data() as Map<String, dynamic>;
        final Map<String, dynamic> savedChatsMap = userData['saved_chats'] as Map<String, dynamic>? ?? {};
        final List<Map<String, dynamic>> chatList = savedChatsMap.values.map((e) => Map<String, dynamic>.from(e as Map)).toList();

        chatList.sort((a, b) {
            final Timestamp? aTimestamp = a['timestamp'];
            final Timestamp? bTimestamp = b['timestamp'];
            return (bTimestamp?.millisecondsSinceEpoch ?? 0).compareTo(aTimestamp?.millisecondsSinceEpoch ?? 0);
        });

        if (chatList.isEmpty) {
          return emptyView("Chưa có cuộc trò chuyện nào.");
        }

        return RefreshIndicator(
          onRefresh: _handleRefresh,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            itemCount: chatList.length,
            itemBuilder: (context, index) {
              final chat = chatList[index];
              final String? peerId = chat['peerId'];
              final String lastMsg = chat['lastMessage'] ?? '';
              final bool isSeen = chat['isSeen'] ?? true;
              final int unreadCount = chat['unreadCount'] ?? 0;
              final Timestamp? timestamp = chat['timestamp'];

              if (peerId == null) return const SizedBox.shrink();
              
              final bool hasUnread = unreadCount > 0 && !isSeen;

              return FutureBuilder<MessageUserModel?>(
                future: controller.getUserDetail(peerId),
                builder: (context, userSnapshot) {
                  if (!userSnapshot.hasData) return const SizedBox.shrink();
                  final user = userSnapshot.data!;

                  return Container(
                    margin: const EdgeInsets.symmetric(vertical: 4.0),
                    decoration: BoxDecoration(
                      color: itemBackgroundColor,
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        radius: 28,
                        backgroundImage: user.avatarUrl.isNotEmpty ? NetworkImage(user.avatarUrl) : null,
                        child: user.avatarUrl.isEmpty ? Text(user.username[0].toUpperCase()) : null,
                      ),
                      title: Text(
                        user.username,
                        style: TextStyle(fontWeight: hasUnread ? FontWeight.bold : FontWeight.normal),
                      ),
                      subtitle: Text(
                        lastMsg,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: hasUnread ? Theme.of(context).colorScheme.primary : Colors.grey,
                          fontWeight: hasUnread ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                           Text(
                            _formatChatTimestamp(context, timestamp),
                            style: TextStyle(
                              fontSize: 12,
                              color: hasUnread ? Theme.of(context).colorScheme.primary : Colors.grey,
                            ),
                          ),
                          if (hasUnread)
                            Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: CircleAvatar(
                                radius: 10,
                                backgroundColor: Theme.of(context).colorScheme.primary,
                                child: Text(
                                  unreadCount.toString(),
                                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                        ],
                      ),
                      onTap: () => controller.navigateToChat(context, user),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}

// --- TAB 2: MỌI NGƯỜI (Phân loại) ---
class _PeopleTab extends StatelessWidget {
  final MessagesController controller;
  const _PeopleTab({required this.controller});

  @override
  Widget build(BuildContext context) {
    if (controller.currentUserId == null) {
      return const Center(child: Text("Vui lòng đăng nhập để xem mọi người."));
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: controller.getCurrentUserStream(),
      builder: (context, mySnapshot) {
        if (!mySnapshot.hasData) return const Center(child: CircularProgressIndicator());

        final myData = mySnapshot.data!.data() as Map<String, dynamic>? ?? {};
        final List<String> myFollowingIds = List<String>.from(myData['friends'] ?? []);

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('users').where('friends', arrayContains: controller.currentUserId).snapshots(),
          builder: (context, followersSnapshot) {
            if (!followersSnapshot.hasData) return const SizedBox();

            return StreamBuilder<QuerySnapshot>(
              stream: controller.getAllUsersStream(),
              builder: (context, allUsersSnapshot) {
                if (!allUsersSnapshot.hasData) return const SizedBox();

                final List<DocumentSnapshot> followerDocs = followersSnapshot.data!.docs;
                List<String> friendIds = [];
                List<String> justFollowingIds = [];

                for (String id in myFollowingIds) {
                  if (followerDocs.any((doc) => doc.id == id)) {
                    friendIds.add(id);
                  } else {
                    justFollowingIds.add(id);
                  }
                }

                final List<DocumentSnapshot> allDocs = allUsersSnapshot.data!.docs;
                final List<DocumentSnapshot> otherDocs = allDocs.where((doc) {
                  return doc.id != controller.currentUserId && !myFollowingIds.contains(doc.id) && !followerDocs.any((f) => f.id == doc.id);
                }).toList();

                return ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                  children: [
                    if (followerDocs.isNotEmpty) ...[
                      _buildSectionHeader("Người theo dõi"),
                      ...followerDocs.map((doc) => _buildUserTile(context, doc)),
                    ],
                    if (myFollowingIds.isNotEmpty) ...[
                      _buildSectionHeader("Người bạn đang theo dõi"),
                      ...friendIds.map((id) => _buildUserTileById(context, id, isFriend: true)),
                      ...justFollowingIds.map((id) => _buildUserTileById(context, id, isFriend: false)),
                    ],
                    if (otherDocs.isNotEmpty) ...[
                      _buildSectionHeader("Gợi ý khác"),
                      ...otherDocs.map((doc) => _buildUserTile(context, doc)),
                    ]
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.grey)),
    );
  }

  Widget _buildUserTile(BuildContext context, DocumentSnapshot doc) {
    final userData = doc.data() as Map<String, dynamic>;
    final userId = doc.id;
    return _buildTileUI(context, userId, userData);
  }

  Widget _buildUserTileById(BuildContext context, String userId, {bool isFriend = false}) {
    return FutureBuilder<MessageUserModel?>(
      future: controller.getUserDetail(userId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        final user = snapshot.data!;
        final map = {'username': user.username, 'avatarUrl': user.avatarUrl, 'email': user.email};
        return _buildTileUI(context, userId, map, isFriend: isFriend);
      },
    );
  }

  Widget _buildTileUI(BuildContext context, String uid, Map<String, dynamic> data, {bool isFriend = false}) {
    final String name = data['username'] ?? 'User';
    final String avatar = data['avatarUrl'] ?? '';
    final String email = data['email'] ?? '';

    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4.0),
      decoration: BoxDecoration(
        color: itemBackgroundColor,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
          child: avatar.isEmpty ? Text(name[0].toUpperCase()) : null,
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w500)),
        subtitle: Text(isFriend ? "Bạn bè" : email, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.message_outlined),
        onTap: () => controller.navigateToChatById(context, uid, name),
      ),
    );
  }
}
