// search/views/search_view.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';

import '/services/localization/applocalizations.dart';
import '/follow/views/follow_profile_view.dart';
import '../controllers/search_controller.dart' as app_search;
import '/post/views/detail_post_view.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({Key? key}) : super(key: key);

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> with TickerProviderStateMixin {
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => app_search.SearchController()..init(this),
      child: const _SearchViewBody(),
    );
  }
}

class _SearchViewBody extends StatelessWidget {
  const _SearchViewBody({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<app_search.SearchController>();
    final controllerRead = context.read<app_search.SearchController>();

    final localizations = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLightMode = theme.brightness == Brightness.light;

    final Color searchBarColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);
    final Color itemBackgroundColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,

      // 1. APP BAR
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        leading: Navigator.canPop(context)
            ? IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context))
            : null,
        title: TextField(
          controller: controller.searchInputController,
          focusNode: controller.focusNode,
          textInputAction: TextInputAction.search,
          onSubmitted: controllerRead.onSubmitted,
          style: const TextStyle(fontSize: 18.0),
          decoration: InputDecoration(
            hintText: localizations.translate('searchHint'),
            hintStyle: TextStyle(fontSize: 18.0, color: colorScheme.onSurfaceVariant),
            prefixIcon: Icon(Icons.search, color: colorScheme.onSurfaceVariant),
            suffixIcon: controller.query.isNotEmpty
                ? IconButton(icon: const Icon(Icons.clear), onPressed: controllerRead.clearSearch)
                : null,
            filled: true,
            fillColor: searchBarColor,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(vertical: 0.0, horizontal: 16.0),
            isDense: true,
          ),
        ),
      ),

      body: Column(
        children: [
          // 2. TAB BAR (Tách rời, nằm dưới AppBar)
          if (controller.query.isNotEmpty && controller.tabController != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(vertical: 8.0),
              child: TabBar(
                controller: controller.tabController,
                isScrollable: false, // Chia đều 4 cột
                labelPadding: EdgeInsets.zero,

                indicator: BoxDecoration(
                  color: colorScheme.primary,
                  borderRadius: BorderRadius.circular(12.0),
                ),
                indicatorSize: TabBarIndicatorSize.label,

                labelColor: colorScheme.onPrimary,
                unselectedLabelColor: colorScheme.onSurfaceVariant,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal, fontSize: 13),
                overlayColor: MaterialStateProperty.all(Colors.transparent),

                tabs: [
                  _buildFixedSizeTab(context, 'Tất Cả'),
                  _buildFixedSizeTab(context, 'Người dùng'),
                  _buildFixedSizeTab(context, 'Bài đăng'),
                  _buildFixedSizeTab(context, 'Ảnh'),
                ],
              ),
            ),

          // 3. BODY CONTENT
          Expanded(
            child: controller.query.isEmpty
            // CASE A: MẶC ĐỊNH (Lịch sử + Gợi ý)
                ? _DefaultView(itemBackgroundColor: itemBackgroundColor)
            // CASE B: KẾT QUẢ TÌM KIẾM
                : (controller.tabController != null
                ? TabBarView(
              controller: controller.tabController,
              children: [
                _AllTab(query: controller.query, itemColor: itemBackgroundColor),
                _PeopleTab(query: controller.query, itemColor: itemBackgroundColor),
                _PostsTab(query: controller.query, itemColor: itemBackgroundColor),
                _PhotosTab(query: controller.query),
              ],
            )
                : const SizedBox()),
          ),
        ],
      ),
    );
  }

  // Helper Tab
  Widget _buildFixedSizeTab(BuildContext context, String text) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double tabContentWidth = screenWidth * 0.20;
    return Tab(
      height: 32,
      child: Container(
        width: tabContentWidth,
        alignment: Alignment.center,
        child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

// ==================================================
// VIEW: MẶC ĐỊNH (LỊCH SỬ + GỢI Ý)
// ==================================================
class _DefaultView extends StatelessWidget {
  final Color itemBackgroundColor;
  const _DefaultView({required this.itemBackgroundColor});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<app_search.SearchController>();
    final controllerRead = context.read<app_search.SearchController>();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- PHẦN 1: LỊCH SỬ ---
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Gần đây', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                if (controller.searchHistory.isNotEmpty)
                  GestureDetector(
                    onTap: controllerRead.clearAllHistory,
                    child: const Text("Xóa tất cả", style: TextStyle(fontSize: 12, color: Colors.grey)),
                  )
              ],
            ),
          ),

          if (controller.searchHistory.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24.0),
              child: Center(child: Text("Không có lịch sử tìm kiếm", style: TextStyle(fontSize: 16, color: Colors.grey))),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: controller.searchHistory.length,
              itemBuilder: (context, index) {
                final text = controller.searchHistory[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 8.0),
                  decoration: BoxDecoration(
                    color: itemBackgroundColor,
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.history),
                    title: Text(text),
                    onTap: () => controllerRead.onHistoryItemTapped(text),
                    trailing: IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => controllerRead.removeFromHistory(text),
                    ),
                  ),
                );
              },
            ),

          const Divider(height: 32, thickness: 1),

          // --- PHẦN 2: GỢI Ý (BẠN CỦA BẠN) ---
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('Gợi ý cho bạn', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),

          StreamBuilder<DocumentSnapshot>(
            stream: controllerRead.getCurrentUserStream(),
            builder: (context, currentUserSnapshot) {
              if (!currentUserSnapshot.hasData) return const Center(child: CircularProgressIndicator());

              final userData = currentUserSnapshot.data!.data() as Map<String, dynamic>? ?? {};
              final myFollowingIds = List<String>.from(userData['friends'] ?? []);

              return StreamBuilder<QuerySnapshot>(
                stream: controllerRead.getAllUsersStream(),
                builder: (context, allUsersSnapshot) {
                  if (!allUsersSnapshot.hasData) return const SizedBox();

                  var allDocs = allUsersSnapshot.data!.docs;
                  var filteredDocs = allDocs.where((doc) {
                    if (controllerRead.currentUserId == null) return true;
                    return doc.id != controllerRead.currentUserId && !myFollowingIds.contains(doc.id);
                  }).toList();

                  Map<String, List<String>> mutualConnections = {};
                  if (controllerRead.currentUserId != null && myFollowingIds.isNotEmpty) {
                    final myFriendsDocs = allDocs.where((doc) => myFollowingIds.contains(doc.id));
                    for (var friendDoc in myFriendsDocs) {
                      final friendData = friendDoc.data() as Map<String, dynamic>;
                      final String friendName = friendData['username'] ?? 'User';
                      final List<dynamic> friendsOfFriend = friendData['friends'] ?? [];
                      for (var potentialId in friendsOfFriend) {
                        if (potentialId != controllerRead.currentUserId && !myFollowingIds.contains(potentialId)) {
                          if (!mutualConnections.containsKey(potentialId)) { mutualConnections[potentialId] = []; }
                          mutualConnections[potentialId]!.add(friendName);
                        }
                      }
                    }
                    filteredDocs.sort((a, b) {
                      int countA = mutualConnections[a.id]?.length ?? 0;
                      int countB = mutualConnections[b.id]?.length ?? 0;
                      return countB.compareTo(countA);
                    });
                  }

                  final displayDocs = filteredDocs.take(10).toList();

                  if (displayDocs.isEmpty) {
                    return const Padding(padding: EdgeInsets.all(16), child: Center(child: Text("Chưa có gợi ý mới.", style: TextStyle(fontSize: 16, color: Colors.grey))));
                  }

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: displayDocs.length,
                    itemBuilder: (context, index) {
                      final doc = displayDocs[index];
                      final data = doc.data() as Map<String, dynamic>;
                      final userId = doc.id;

                      String subtitle = "Gợi ý cho bạn";
                      List<String>? mutuals = mutualConnections[userId];
                      if (mutuals != null && mutuals.isNotEmpty) {
                        if (mutuals.length == 1) {
                          subtitle = "${mutuals[0]} đã theo dõi";
                        } else {
                          subtitle = "${mutuals[0]} và ${mutuals.length - 1} người khác đã theo dõi";
                        }
                      }

                      return _UserListTile(
                        docId: userId,
                        data: data,
                        backgroundColor: itemBackgroundColor,
                        subtitleOverride: subtitle,
                        onTapCallback: () => controllerRead.addToHistory(data['username'] ?? 'User'),
                      );
                    },
                  );
                },
              );
            },
          ),
          const SizedBox(height: 50),
        ],
      ),
    );
  }
}

// ==================================================
// TAB 1: TẤT CẢ
// ==================================================
class _AllTab extends StatelessWidget {
  final String query;
  final Color itemColor;
  const _AllTab({required this.query, required this.itemColor});

  @override
  Widget build(BuildContext context) {
    if (query.isEmpty) return const SizedBox();
    final controllerRead = context.read<app_search.SearchController>();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 8), child: Text('Người dùng', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          StreamBuilder<List<DocumentSnapshot>>(
            stream: controllerRead.searchUsersStream(query, limit: 3),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox();
              final docs = snapshot.data!;
              if (docs.isEmpty) return const Padding(padding: EdgeInsets.all(16), child: Center(child: Text('Không tìm thấy.', style: TextStyle(fontSize: 16, color: Colors.grey))));
              return ListView.builder(
                shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length, padding: const EdgeInsets.symmetric(horizontal: 16),
                itemBuilder: (context, index) => _UserListTile(docId: docs[index].id, data: docs[index].data() as Map<String, dynamic>, backgroundColor: itemColor, onTapCallback: () => controllerRead.addToHistory(docs[index]['username'] ?? 'User')),
              );
            },
          ),
          Center(child: TextButton(onPressed: () => controllerRead.animateToTab(1), child: const Text('Xem thêm người dùng', style: TextStyle(fontSize: 15)))),
          const Divider(thickness: 1, color: Colors.grey),
          const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 8), child: Text('Bài đăng', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: controllerRead.searchPostsStream(query, limit: 10) as Stream<QuerySnapshot<Map<String, dynamic>>>?,
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) return const Padding(padding: EdgeInsets.all(16), child: Center(child: Text('Không có bài viết nào.', style: TextStyle(fontSize: 16, color: Colors.grey))));
              return ListView.builder(
                shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length, padding: const EdgeInsets.symmetric(horizontal: 16),
                itemBuilder: (context, index) {
                  final postSnapshot = docs[index];
                  return _PostCard(
                    postSnapshot: postSnapshot,
                    backgroundColor: itemColor,
                    onTapCallback: () => controllerRead.addToHistory(postSnapshot.data()['content'] ?? ''),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 50),
        ],
      ),
    );
  }
}

// ==================================================
// TAB 2: NGƯỜI DÙNG
// ==================================================
class _PeopleTab extends StatelessWidget {
  final String query; final Color itemColor;
  const _PeopleTab({required this.query, required this.itemColor});
  @override
  Widget build(BuildContext context) {
    final controllerRead = context.read<app_search.SearchController>();
    return StreamBuilder<List<DocumentSnapshot>>(
      stream: controllerRead.searchUsersStream(query, limit: 20),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!;
        if (docs.isEmpty) return const Center(child: Text('Không tìm thấy.', style: TextStyle(fontSize: 16, color: Colors.grey)));
        return ListView.builder(
          itemCount: docs.length, padding: const EdgeInsets.all(16),
          itemBuilder: (context, index) => _UserListTile(docId: docs[index].id, data: docs[index].data() as Map<String, dynamic>, backgroundColor: itemColor, onTapCallback: () => controllerRead.addToHistory(docs[index]['username'] ?? 'User')),
        );
      },
    );
  }
}

// ==================================================
// TAB 3: BÀI ĐĂNG
// ==================================================
class _PostsTab extends StatelessWidget {
  final String query; final Color itemColor;
  const _PostsTab({required this.query, required this.itemColor});
  @override
  Widget build(BuildContext context) {
    final controllerRead = context.read<app_search.SearchController>();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: controllerRead.searchPostsStream(query, limit: 20) as Stream<QuerySnapshot<Map<String, dynamic>>>?,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Center(child: Text('Không tìm thấy.', style: TextStyle(fontSize: 16, color: Colors.grey)));
        return ListView.builder(
          padding: const EdgeInsets.all(16), itemCount: docs.length,
          itemBuilder: (context, index) {
            final postSnapshot = docs[index];
            return _PostCard(
              postSnapshot: postSnapshot,
              backgroundColor: itemColor,
              onTapCallback: () => controllerRead.addToHistory(postSnapshot.data()['content'] ?? ''),
            );
          },
        );
      },
    );
  }
}

// ==================================================
// TAB 4: ẢNH
// ==================================================
class _PhotosTab extends StatelessWidget {
  final String query;
  const _PhotosTab({required this.query});
  @override
  Widget build(BuildContext context) {
    final controllerRead = context.read<app_search.SearchController>();
    return StreamBuilder<QuerySnapshot>(
      stream: controllerRead.searchPostsStream(query, limit: 30),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final photoDocs = snapshot.data!.docs.where((doc) {
          final d = doc.data() as Map<String, dynamic>;
          return d['imageUrls'] != null && (d['imageUrls'] as List).isNotEmpty;
        }).toList();
        if (photoDocs.isEmpty) return const Center(child: Text('Không có ảnh nào khớp.', style: TextStyle(fontSize: 16, color: Colors.grey)));
        return GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 2, mainAxisSpacing: 2),
          itemCount: photoDocs.length,
          itemBuilder: (context, index) {
            final doc = photoDocs[index]; final data = doc.data() as Map<String, dynamic>;
            final String ownerId = data['userId'] ?? ''; final imgList = data['imageUrls'] as List;
            return GestureDetector(
              onTap: () {
                controllerRead.addToHistory(data['content'] ?? 'Image');
                if (ownerId.isNotEmpty) { Navigator.push(context, MaterialPageRoute(builder: (context) => FollowProfilePage(targetUserId: ownerId, focusPostId: doc.id))); }
              },
              child: CachedNetworkImage(imageUrl: imgList[0], fit: BoxFit.cover, placeholder: (context, url) => Container(color: Colors.grey[300]), errorWidget: (context, url, error) => const Icon(Icons.error)),
            );
          },
        );
      },
    );
  }
}

// ==================================================
// WIDGETS BỔ TRỢ
// ==================================================
class _UserListTile extends StatelessWidget {
  final String docId; final Map<String, dynamic> data; final Color backgroundColor;
  final String? subtitleOverride; final VoidCallback onTapCallback;
  const _UserListTile({required this.docId, required this.data, required this.backgroundColor, required this.onTapCallback, this.subtitleOverride});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8.0),
      decoration: BoxDecoration(color: backgroundColor, borderRadius: BorderRadius.circular(12.0)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundImage: (data['avatarUrl'] != null && data['avatarUrl'] != "") ? NetworkImage(data['avatarUrl']) : null,
          child: (data['avatarUrl'] == null || data['avatarUrl'] == "") ? const Icon(Icons.person) : null,
        ),
        title: Text(data['username'] ?? 'No Name', style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitleOverride ?? data['email'] ?? ''),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
        onTap: () {
          onTapCallback();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => FollowProfilePage(targetUserId: docId),
            ),
          );
        },
      ),
    );
  }
}

class _PostCard extends StatelessWidget {
  final DocumentSnapshot<Map<String, dynamic>> postSnapshot;
  final Color backgroundColor;
  final VoidCallback onTapCallback;

  const _PostCard({
    required this.postSnapshot,
    required this.backgroundColor,
    required this.onTapCallback,
  });

  @override
  Widget build(BuildContext context) {
    final data = postSnapshot.data()!;
    String? firstImage;
    if (data['imageUrls'] != null && (data['imageUrls'] as List).isNotEmpty) {
      firstImage = (data['imageUrls'] as List)[0];
    }

    void navigate() {
      onTapCallback();
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => DetailPostPage(postSnapshot: postSnapshot),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: backgroundColor, borderRadius: BorderRadius.circular(12.0)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(data['username'] ?? 'Người dùng', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('Đã đăng bài viết'),
            onTap: navigate,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(data['content'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
          if (firstImage != null)
            GestureDetector(
              onTap: navigate,
              child: Container(
                margin: const EdgeInsets.only(top: 8),
                height: 200,
                width: double.infinity,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12.0)),
                  child: CachedNetworkImage(
                    imageUrl: firstImage,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(color: Colors.grey[200]),
                    errorWidget: (context, url, error) => const Icon(Icons.error),
                  ),
                ),
              ),
            )
          else
            const SizedBox(height: 8),
        ],
      ),
    );
  }
}
