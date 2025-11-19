import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/services/localization/applocalizations.dart';

class TagFriendsPage extends StatefulWidget {
  final List<String> initiallySelectedIds;

  const TagFriendsPage({
    Key? key,
    required this.initiallySelectedIds,
  }) : super(key: key);

  @override
  State<TagFriendsPage> createState() => _TagFriendsPageState();
}

class _TagFriendsPageState extends State<TagFriendsPage> {
  // Dùng Map để lưu cả ID và Tên (DisplayName)
  late Map<String, String> _selectedUsers;
  Stream<DocumentSnapshot>? _currentUserStream;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    // Khởi tạo Map rỗng, chúng ta sẽ cần query lại tên
    _selectedUsers = {};
    widget.initiallySelectedIds.forEach((id) {
      // Tạm thời thêm ID, tên sẽ được cập nhật khi load
      _selectedUsers[id] = "Đang tải...";
    });

    _currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (_currentUserId != null) {
      _currentUserStream = FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId)
          .snapshots(); // Lắng nghe doc của chính mình
    }
  }

  void _onSave() {
    // Trả về Map<ID, Name>
    Navigator.pop(context, _selectedUsers);
  }

  void _toggleSelection(String userId, String displayName) {
    setState(() {
      if (_selectedUsers.containsKey(userId)) {
        _selectedUsers.remove(userId);
      } else {
        _selectedUsers[userId] = displayName;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text("Gắn thẻ bạn bè", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
        actions: [
          IconButton(
            icon: Icon(Icons.check),
            onPressed: _onSave,
            tooltip: "Lưu lựa chọn",
          )
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _currentUserStream, // Stream doc của user hiện tại
        builder: (context, userSnapshot) {
          if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
            return Center(child: Text("Đang tải danh sách..."));
          }

          // Lấy danh sách ID người tôi đang theo dõi
          final userData = userSnapshot.data!.data() as Map<String, dynamic>;
          final List<String> followingIds = List<String>.from(userData['friends'] ?? []);

          if (followingIds.isEmpty) {
            return Center(child: Text("Bạn chưa theo dõi ai."));
          }

          // Query 2: Lấy thông tin chi tiết của những người đó
          Query followersQuery = FirebaseFirestore.instance
              .collection('users')
              .where(FieldPath.documentId, whereIn: followingIds);

          return StreamBuilder<QuerySnapshot>(
              stream: followersQuery.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text("Lỗi tải danh sách: ${snapshot.error}"));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text("Không tìm thấy thông tin người bạn theo dõi."));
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
                    final bool isSelected = _selectedUsers.containsKey(userId);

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
                            _toggleSelection(userId, displayName);
                          },
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        onTap: () {
                          _toggleSelection(userId, displayName);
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