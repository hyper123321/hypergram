// search_view.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';

import '/services/localization/applocalizations.dart';
import '/follow/views/follow_profile_view.dart';

import '/search/controllers/search_controller.dart' as app_search; // Alias để tránh trùng tên với Flutter SearchController
// import 'search_model.dart';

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
    final Color searchBarColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // --- 1. THANH TÌM KIẾM ---
            Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 8.0),
              child: TextField(
                controller: controller.searchInputController,
                focusNode: controller.focusNode,
                textInputAction: TextInputAction.search,
                onSubmitted: controllerRead.onSubmitted,
                decoration: InputDecoration(
                  hintText: localizations.translate('searchHint'),
                  prefixIcon: Icon(Icons.search, color: colorScheme.onSurfaceVariant),
                  suffixIcon: controller.query.isNotEmpty
                      ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: controllerRead.clearSearch,
                  )
                      : null,
                  filled: true,
                  fillColor: searchBarColor,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(30.0), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12.0),
                ),
              ),
            ),

            // --- 2. THANH TAB ---
            if (controller.tabController != null)
              Container(
                height: 45,
                margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                child: TabBar(
                  controller: controller.tabController,
                  indicator: BoxDecoration(
                    color: colorScheme.primary,
                    borderRadius: BorderRadius.circular(25.0),
                  ),
                  labelColor: colorScheme.onPrimary,
                  unselectedLabelColor: colorScheme.onSurfaceVariant,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  tabs: const [
                    Tab(text: 'Tất Cả'),
                    Tab(text: 'Người'),
                    Tab(text: 'Bài viết'),
                    Tab(text: 'Ảnh'),
                  ],
                ),
              ),

            // --- 3. KẾT QUẢ ---
            if (controller.tabController != null)
              Expanded(
                child: TabBarView(
                  controller: controller.tabController,
                  children: [
                    _AllTab(query: controller.query),
                    _PeopleTab(query: controller.query),
                    _PostsTab(query: controller.query),
                    _PhotosTab(query: controller.query),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ==================================================
// TAB 1: TẤT CẢ
// ==================================================
class _AllTab extends StatelessWidget {
  final String query;
  const _AllTab({required this.query});

  @override
  Widget build(BuildContext context) {
    if (query.isEmpty) return const Center(child: Text('Nhập từ khóa để tìm tất cả...'));
    final controllerRead = context.read<app_search.SearchController>();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // NGƯỜI DÙNG (Limit 3)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Mọi người', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          StreamBuilder<QuerySnapshot>(
            stream: controllerRead.searchUsersStream(query, limit: 3),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox();
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) return const Padding(padding: EdgeInsets.all(16), child: Text('Không tìm thấy người dùng nào.'));

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data() as Map<String, dynamic>;
                  return _UserListTile(docId: doc.id, data: data);
                },
              );
            },
          ),

          Center(
            child: TextButton(
              onPressed: () => controllerRead.animateToTab(1), // Chuyển sang Tab Người
              child: const Text('Xem thêm người dùng'),
            ),
          ),

          const Divider(thickness: 5, color: Colors.black12),

          // BÀI VIẾT (Limit 10)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Bài viết', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          StreamBuilder<QuerySnapshot>(
            stream: controllerRead.searchPostsStream(query, limit: 10),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) return const Padding(padding: EdgeInsets.all(16), child: Text('Không có bài viết nào.'));

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data() as Map<String, dynamic>;
                  return _PostCard(docId: doc.id, data: data);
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
// TAB 2: NGƯỜI (PEOPLE)
// ==================================================
class _PeopleTab extends StatelessWidget {
  final String query;
  const _PeopleTab({required this.query});

  @override
  Widget build(BuildContext context) {
    if (query.isEmpty) return const Center(child: Text('Nhập tên...'));
    final controllerRead = context.read<app_search.SearchController>();

    return StreamBuilder<QuerySnapshot>(
      stream: controllerRead.searchUsersStream(query, limit: 20),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Center(child: Text('Không tìm thấy người dùng.'));

        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>;
            return _UserListTile(docId: doc.id, data: data);
          },
        );
      },
    );
  }
}

// ==================================================
// TAB 3: BÀI VIẾT (POSTS)
// ==================================================
class _PostsTab extends StatelessWidget {
  final String query;
  const _PostsTab({required this.query});

  @override
  Widget build(BuildContext context) {
    if (query.isEmpty) return const Center(child: Text('Nhập nội dung...'));
    final controllerRead = context.read<app_search.SearchController>();

    return StreamBuilder<QuerySnapshot>(
      stream: controllerRead.searchPostsStream(query, limit: 20),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Center(child: Text('Không tìm thấy bài viết.'));

        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>;
            return _PostCard(docId: doc.id, data: data);
          },
        );
      },
    );
  }
}

// ==================================================
// TAB 4: ẢNH (PHOTOS)
// ==================================================
class _PhotosTab extends StatelessWidget {
  final String query;
  const _PhotosTab({required this.query});

  @override
  Widget build(BuildContext context) {
    if (query.isEmpty) return const Center(child: Text('Nhập từ khóa...'));
    final controllerRead = context.read<app_search.SearchController>();

    return StreamBuilder<QuerySnapshot>(
      stream: controllerRead.searchPostsStream(query, limit: 30),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        // Lọc phía client: Chỉ lấy bài có ảnh
        final photoDocs = snapshot.data!.docs.where((doc) {
          final d = doc.data() as Map<String, dynamic>;
          return d['imageUrls'] != null && (d['imageUrls'] as List).isNotEmpty;
        }).toList();

        if (photoDocs.isEmpty) return const Center(child: Text('Không có ảnh nào khớp.'));

        return GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, crossAxisSpacing: 2, mainAxisSpacing: 2
          ),
          itemCount: photoDocs.length,
          itemBuilder: (context, index) {
            final doc = photoDocs[index];
            final data = doc.data() as Map<String, dynamic>;
            final String ownerId = data['userId'] ?? '';
            final imgList = data['imageUrls'] as List;

            return GestureDetector(
              onTap: () {
                if (ownerId.isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FollowProfilePage(
                        targetUserId: ownerId,
                        focusPostId: doc.id, // Focus vào bài viết
                      ),
                    ),
                  );
                }
              },
              child: CachedNetworkImage(
                imageUrl: imgList[0],
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(color: Colors.grey[300]),
                errorWidget: (context, url, error) => const Icon(Icons.error),
              ),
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
  final String docId;
  final Map<String, dynamic> data;

  const _UserListTile({required this.docId, required this.data});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundImage: (data['avatarUrl'] != null && data['avatarUrl'] != "")
            ? NetworkImage(data['avatarUrl'])
            : null,
        child: (data['avatarUrl'] == null || data['avatarUrl'] == "") ? const Icon(Icons.person) : null,
      ),
      title: Text(data['displayName'] ?? 'No Name', style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(data['email'] ?? ''),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => FollowProfilePage(targetUserId: docId),
          ),
        );
      },
    );
  }
}

class _PostCard extends StatelessWidget {
  final String docId;
  final Map<String, dynamic> data;

  const _PostCard({required this.docId, required this.data});

  @override
  Widget build(BuildContext context) {
    final String ownerId = data['userId'] ?? '';
    String? firstImage;
    if (data['imageUrls'] != null && (data['imageUrls'] as List).isNotEmpty) {
      firstImage = (data['imageUrls'] as List)[0];
    }

    void navigateToProfile() {
      if (ownerId.isNotEmpty) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => FollowProfilePage(
              targetUserId: ownerId,
              focusPostId: docId,
            ),
          ),
        );
      }
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(data['username'] ?? 'Người dùng', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('Đã đăng bài viết'),
            onTap: navigateToProfile,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(data['content'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
          if (firstImage != null)
            GestureDetector(
              onTap: navigateToProfile,
              child: Container(
                margin: const EdgeInsets.only(top: 8),
                height: 200,
                width: double.infinity,
                child: CachedNetworkImage(
                  imageUrl: firstImage,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(color: Colors.grey[200]),
                  errorWidget: (context, url, error) => const Icon(Icons.error),
                ),
              ),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}