// messages/views/message_search_view.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import '../controllers/messages_controller.dart';
import '../models/messages_model.dart';

class MessageSearchPage extends StatefulWidget {
  const MessageSearchPage({Key? key}) : super(key: key);

  @override
  State<MessageSearchPage> createState() => _MessageSearchPageState();
}

// Helper class to hold the result of a message search
class _MessageSearchResult {
  final MessageUserModel user;
  final String matchingMessage;
  final Timestamp? timestamp;
  _MessageSearchResult({required this.user, required this.matchingMessage, this.timestamp});
}

class _MessageSearchPageState extends State<MessageSearchPage> {
  final TextEditingController _searchController = TextEditingController();
  final MessagesController _controller = MessagesController();
  String _query = "";
  bool _showAllUsers = false;
  bool _showAllMessages = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<_MessageSearchResult>> _searchChatsForMessage(String query) async {
    if (query.isEmpty || _controller.currentUserId == null) return [];

    final Map<String, Map<String, dynamic>> matchedChats = {}; // peerId -> {message: '...', timestamp: 123...}
    final queryLower = query.toLowerCase();
    final userDoc = await FirebaseFirestore.instance.collection('users').doc(_controller.currentUserId).get();
    if (!userDoc.exists) return [];

    final savedChats = (userDoc.data()?['saved_chats'] as Map<String, dynamic>?) ?? {};
    final peerIds = savedChats.keys;

    final dbRef = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: 'https://hypergram-141104-default-rtdb.asia-southeast1.firebasedatabase.app',
    ).ref('chat_rooms');

    for (final peerId in peerIds) {
      List<String> ids = [_controller.currentUserId!, peerId]..sort();
      String chatRoomId = ids.join('_');
      final snapshot = await dbRef.child(chatRoomId).get();

      if (snapshot.exists && snapshot.value is Map) {
        (snapshot.value as Map).forEach((key, value) {
          final msgData = Map<String, dynamic>.from(value as Map);
          final text = msgData['text'] as String? ?? '';
          final type = msgData['type'] as String? ?? '';
          if (type == 'text' && text.toLowerCase().contains(queryLower)) {
            if (!matchedChats.containsKey(peerId)) {
               final timestamp = msgData['timestamp'];
               matchedChats[peerId] = {
                 'message': text,
                 'timestamp': timestamp,
               };
            }
          }
        });
      }
    }

    if (matchedChats.isEmpty) return [];

    final List<_MessageSearchResult> results = [];
    for (final entry in matchedChats.entries) {
      final userModel = await _controller.getUserDetail(entry.key);
      if (userModel != null) {
        final ts = entry.value['timestamp'];
        results.add(_MessageSearchResult(
          user: userModel,
          matchingMessage: entry.value['message'],
          timestamp: ts is int ? Timestamp.fromMillisecondsSinceEpoch(ts) : null,
        ));
      }
    }
    return results;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLightMode = theme.brightness == Brightness.light;
    final searchBarColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 1,
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
        title: TextField(
          controller: _searchController,
          autofocus: true,
          onChanged: (val) => setState(() => _query = val.trim()),
          style: const TextStyle(fontSize: 18.0),
          decoration: InputDecoration(
            hintText: "Tìm kiếm...",
            hintStyle: TextStyle(fontSize: 18.0, color: colorScheme.onSurfaceVariant),
            prefixIcon: Icon(Icons.search, color: colorScheme.onSurfaceVariant),
            suffixIcon: _query.isNotEmpty
                ? IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() { _searchController.clear(); _query = ""; }))
                : null,
            filled: true,
            fillColor: searchBarColor,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(30.0), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(vertical: 0.0, horizontal: 16.0),
            isDense: true,
          ),
        ),
      ),
      body: _query.isEmpty
          ? _InitialPeopleView(controller: _controller)
          : _buildCombinedSearchResults(),
    );
  }

  Widget _buildCombinedSearchResults() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('username', isGreaterThanOrEqualTo: _query)
          .where('username', isLessThan: '$_query\uf8ff')
          .limit(21)
          .snapshots(),
      builder: (context, userSnapshot) {
        return FutureBuilder<List<_MessageSearchResult>>(
          future: _searchChatsForMessage(_query),
          builder: (context, messageSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting || messageSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final userDocs = (userSnapshot.data?.docs ?? []).where((doc) => doc.id != _controller.currentUserId).toList();
            final messageResults = messageSnapshot.data ?? [];

            final bool hasUsers = userDocs.isNotEmpty;
            final bool hasMessages = messageResults.isNotEmpty;

            if (!hasUsers && !hasMessages) {
              return const Center(child: Text("Không tìm thấy kết quả nào."));
            }

            return ListView(
              padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
              children: [
                if (hasUsers) _buildUserSearchList(userDocs),
                if (hasUsers && hasMessages) const SizedBox(height: 16), // Add space instead of divider
                if (hasMessages) _buildMessageSearchList(messageResults),
              ],
            );
          },
        );
      },
    );
  }
  
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.grey)),
    );
  }

  Widget _buildUserSearchList(List<DocumentSnapshot> docs) {
    final displayCount = _showAllUsers ? docs.length : (docs.length > 5 ? 5 : docs.length);
    final bool hasMore = docs.length > 5;
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final itemBackgroundColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader("Mọi người"),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: displayCount,
          itemBuilder: (context, index) {
            final userModel = MessageUserModel.fromDocument(docs[index]);
            return Container(
              margin: const EdgeInsets.symmetric(vertical: 4.0),
              decoration: BoxDecoration(color: itemBackgroundColor, borderRadius: BorderRadius.circular(12.0)),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundImage: userModel.avatarUrl.isNotEmpty ? NetworkImage(userModel.avatarUrl) : null,
                  child: userModel.avatarUrl.isEmpty ? Text(userModel.username.isNotEmpty ? userModel.username[0] : '?') : null,
                ),
                title: Text(userModel.username, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(userModel.email),
                onTap: () => _controller.navigateToChat(context, userModel),
              ),
            );
          },
        ),
        if (hasMore && !_showAllUsers)
          Center(child: TextButton(onPressed: () => setState(() => _showAllUsers = true), child: const Text("Hiển thị thêm"))),
      ],
    );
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
      return DateFormat.E('vi_VN').format(messageDate);
    } else {
      return DateFormat('dd/MM').format(messageDate);
    }
  }

  Widget _buildHighlightedSubtitle(String text, String query, BuildContext context) {
    final theme = Theme.of(context);
    final defaultColor = theme.textTheme.bodySmall?.color ?? Colors.grey;
    final highlightColor = theme.colorScheme.primary;
    if (query.isEmpty) return Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: defaultColor));

    final spans = <TextSpan>[];
    int start = 0;
    int indexOfQuery;
    while (start < text.length && (indexOfQuery = text.toLowerCase().indexOf(query.toLowerCase(), start)) != -1) {
      if (indexOfQuery > start) spans.add(TextSpan(text: text.substring(start, indexOfQuery), style: TextStyle(color: defaultColor)));
      final endOfQuery = indexOfQuery + query.length;
      spans.add(TextSpan(text: text.substring(indexOfQuery, endOfQuery), style: TextStyle(fontWeight: FontWeight.bold, color: highlightColor)));
      start = endOfQuery;
    }
    if (start < text.length) spans.add(TextSpan(text: text.substring(start), style: TextStyle(color: defaultColor)));

    return RichText(text: TextSpan(children: spans), maxLines: 1, overflow: TextOverflow.ellipsis);
  }

  Widget _buildMessageSearchList(List<_MessageSearchResult> results) {
    final displayCount = _showAllMessages ? results.length : (results.length > 8 ? 8 : results.length);
    final bool hasMore = results.length > 8;
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final itemBackgroundColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader("Tin nhắn"),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: displayCount,
          itemBuilder: (context, index) {
            final result = results[index];
            return Container(
              margin: const EdgeInsets.symmetric(vertical: 4.0),
              decoration: BoxDecoration(color: itemBackgroundColor, borderRadius: BorderRadius.circular(12.0)),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundImage: result.user.avatarUrl.isNotEmpty ? NetworkImage(result.user.avatarUrl) : null,
                  child: result.user.avatarUrl.isEmpty ? Text(result.user.username.isNotEmpty ? result.user.username[0] : '?') : null,
                ),
                title: Text(result.user.username, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: _buildHighlightedSubtitle(result.matchingMessage, _query, context),
                trailing: Text(
                  _formatChatTimestamp(context, result.timestamp),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                onTap: () => _controller.navigateToChat(context, result.user),
              ),
            );
          },
        ),
        if (hasMore && !_showAllMessages)
          Center(child: TextButton(onPressed: () => setState(() => _showAllMessages = true), child: const Text("Hiển thị thêm"))),
      ],
    );
  }
}


// --- WIDGET HIỂN THỊ BAN ĐẦU (GIỐNG TAB MỌI NGƯỜI) ---
class _InitialPeopleView extends StatelessWidget {
  final MessagesController controller;
  const _InitialPeopleView({required this.controller});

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

                final allDocs = allUsersSnapshot.data!.docs;
                final otherDocs = allDocs.where((doc) {
                  return doc.id != controller.currentUserId &&
                      !myFollowingIds.contains(doc.id) &&
                      !followerDocs.any((f) => f.id == doc.id);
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
      padding: const EdgeInsets.fromLTRB(0, 16, 16, 8),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.grey)),
    );
  }

  Widget _buildUserTile(BuildContext context, DocumentSnapshot doc) {
    final userData = doc.data() as Map<String, dynamic>;
    return _buildTileUI(context, doc.id, userData);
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
    final name = data['username'] ?? 'User';
    final avatar = data['avatarUrl'] ?? '';
    final email = data['email'] ?? '';

    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final itemBackgroundColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);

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
