// select_follow_view.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '/services/localization/applocalizations.dart';

import '/post/controllers/select_follow_controller.dart';
// import 'select_follow_model.dart'; // (Không bắt buộc import nếu dùng qua controller)

class SelectFollowersPage extends StatelessWidget {
  final String selectionType; // 'selected' hoặc 'excluded'
  final List<String> initiallySelectedIds;

  const SelectFollowersPage({
    Key? key,
    required this.selectionType,
    required this.initiallySelectedIds,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SelectFollowController(
        selectionType: selectionType,
        initialIds: initiallySelectedIds,
      ),
      child: const _SelectFollowersView(),
    );
  }
}

class _SelectFollowersView extends StatelessWidget {
  const _SelectFollowersView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SelectFollowController>();
    final controllerRead = context.read<SelectFollowController>();

    final localizations = AppLocalizations.of(context);

    // Tiêu đề dựa trên loại lựa chọn
    final title = (controller.model.selectionType == 'selected')
        ? "Chọn người theo dõi" // TODO: Dịch 'selectFollowers'
        : "Loại trừ người theo dõi"; // TODO: Dịch 'excludeFollowers'

    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)),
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
      body: StreamBuilder<QuerySnapshot>(
        stream: controllerRead.getFollowersStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Lỗi tải danh sách: ${snapshot.error}"));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Bạn chưa có người theo dõi nào."));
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

              // Kiểm tra xem user này có đang được chọn không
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
                      controllerRead.toggleSelection(userId);
                    },
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  onTap: () {
                    controllerRead.toggleSelection(userId);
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