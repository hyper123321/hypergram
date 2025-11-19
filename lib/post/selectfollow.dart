import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/services/localization/applocalizations.dart';

class SelectFollowersPage extends StatefulWidget {
  final String selectionType; // 'selected' hoặc 'excluded'
  final List<String> initiallySelectedIds;

  const SelectFollowersPage({
    Key? key,
    required this.selectionType,
    required this.initiallySelectedIds,
  }) : super(key: key);

  @override
  State<SelectFollowersPage> createState() => _SelectFollowersPageState();
}

class _SelectFollowersPageState extends State<SelectFollowersPage> {
  late Set<String> _selectedIds;
  Stream<QuerySnapshot>? _followersStream;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    // Dùng Set để tối ưu hóa việc kiểm tra (add/remove)
    _selectedIds = widget.initiallySelectedIds.toSet();
    _currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (_currentUserId != null) {
      // Query: Lấy tất cả user đang follow TÔI (họ có ID của tôi trong list 'friends' của họ)
      _followersStream = FirebaseFirestore.instance
          .collection('users')
          .where('friends', arrayContains: _currentUserId)
          .snapshots();
    }
  }

  void _onSave() {
    // Trả về danh sách ID (đã convert từ Set)
    Navigator.pop(context, _selectedIds.toList());
  }

  // --- HÀM MỚI ĐỂ XỬ LÝ VIỆC BẤM VÀO HÀNG ---
  void _toggleSelection(String userId) {
    setState(() {
      if (_selectedIds.contains(userId)) {
        _selectedIds.remove(userId);
      } else {
        _selectedIds.add(userId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final title = (widget.selectionType == 'selected')
        ? "Chọn người theo dõi"
        : "Loại trừ người theo dõi";

    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)),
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
      body: StreamBuilder<QuerySnapshot>(
        stream: _followersStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Lỗi tải danh sách: ${snapshot.error}"));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(child: Text("Bạn chưa có người theo dõi nào."));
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
              final bool isSelected = _selectedIds.contains(userId);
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
                      _toggleSelection(userId);
                    },
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  onTap: () {
                    _toggleSelection(userId);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}