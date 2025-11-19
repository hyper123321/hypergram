// tag_friends_view.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '/services/localization/applocalizations.dart';

import '/post/controllers/tag_friends_controller.dart';
// import 'tag_friends_model.dart';

class TagFriendsPage extends StatelessWidget {
  final List<String> initiallySelectedIds;

  const TagFriendsPage({
    Key? key,
    required this.initiallySelectedIds,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TagFriendsController(initiallySelectedIds),
      child: const _TagFriendsView(),
    );
  }
}

class _TagFriendsView extends StatelessWidget {
  const _TagFriendsView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TagFriendsController>();
    final controllerRead = context.read<TagFriendsController>();

    final localizations = AppLocalizations.of(context);
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("Gắn thẻ bạn bè", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)), // TODO: Dịch 'tagFriends'
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: () => controllerRead.onSave(context),
            tooltip: "Lưu lựa chọn", // TODO: Dịch
          )
        ],
      ),
      // STREAM 1: User hiện tại
      body: StreamBuilder<DocumentSnapshot>(
        stream: controllerRead.getCurrentUserStream(),
        builder: (context, userSnapshot) {
          if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
            return const Center(child: Text("Đang tải danh sách..."));
          }

          // Lấy danh sách ID người tôi đang theo dõi
          final userData = userSnapshot.data!.data() as Map<String, dynamic>;
          final List<String> followingIds = List<String>.from(userData['friends'] ?? []);

          if (followingIds.isEmpty) {
            return const Center(child: Text("Bạn chưa theo dõi ai."));
          }

          // STREAM 2: Thông tin chi tiết các bạn bè
          return StreamBuilder<QuerySnapshot>(
              stream: controllerRead.getFriendsInfoStream(followingIds),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text("Lỗi tải danh sách: ${snapshot.error}"));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text("Không tìm thấy thông tin người bạn theo dõi."));
                }

                final followersDocs = snapshot.data!.docs;

                return ListView.builder(
                  itemCount: followersDocs.length,
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  itemBuilder: (context, index) {
                    final doc = followersDocs[index];
                    final userData = doc.data() as Map<String, dynamic>;
                    final userId = doc.id;
                    final displayName = userData['displayName'] ?? localizations.translate('anonymousUser');

                    final bool isSelected = controller.model.isSelected(userId);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8.0),
                      decoration: BoxDecoration(
                        color: itemBackgroundColor,
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(displayName.isNotEmpty ? displayName[0].toUpperCase() : '?'),
                        ),
                        title: Text(displayName),
                        trailing: Checkbox(
                          value: isSelected,
                          onChanged: (bool? value) {
                            controllerRead.toggleSelection(userId, displayName);
                          },
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        onTap: () {
                          controllerRead.toggleSelection(userId, displayName);
                        },
                      ),
                    );
                  },
                );
              }
          );
        },
      ),
    );
  }
}