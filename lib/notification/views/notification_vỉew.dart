// notification_view.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/services/localization/applocalizations.dart';

import '/notification/controllers/notification_controller.dart';
import '/notification/models/notification_model.dart';

class NotiPage extends StatefulWidget {
  const NotiPage({Key? key}) : super(key: key);

  @override
  State<NotiPage> createState() => _NotiPageState();
}

class _NotiPageState extends State<NotiPage> {
  late NotificationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = NotificationController();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          localizations.translate('notifications'),
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
      ),
      // Stream Auth
      body: StreamBuilder<User?>(
        stream: _controller.authStateChanges,
        builder: (context, authSnapshot) {
          if (authSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final user = authSnapshot.data;

          // CHƯA ĐĂNG NHẬP
          if (user == null) {
            return Center(
              child: Text(
                "Đăng nhập để xem thông báo.",
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 16),
              ),
            );
          }

          // ĐÃ ĐĂNG NHẬP -> Stream Thông báo
          return StreamBuilder<QuerySnapshot>(
            stream: _controller.getNotificationsStream(user.uid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return const Center(child: Text("Không thể tải thông báo."));
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return _buildEmptyView(context);
              }

              final docs = snapshot.data!.docs;

              return RefreshIndicator(
                onRefresh: () async {
                  // Refresh logic giả lập (vì Firestore là realtime)
                  await Future.delayed(const Duration(seconds: 1));
                  if (mounted) setState(() {});
                },
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: docs.length,
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  itemBuilder: (context, index) {
                    // Convert Document -> Model
                    final noti = NotificationModel.fromDocument(docs[index]);

                    return _buildNotificationItem(context, noti, itemBackgroundColor, localizations);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyView(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async { await Future.delayed(const Duration(seconds: 1)); },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.3),
          Center(
            child: Text(
              "Bạn chưa có thông báo nào.",
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationItem(
      BuildContext context,
      NotificationModel noti,
      Color backgroundColor,
      AppLocalizations localizations) {

    final iconColor = noti.getIconColor(Theme.of(context).colorScheme);

    return Container(
      margin: const EdgeInsets.only(bottom: 8.0),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: iconColor.withOpacity(0.1),
          child: Icon(
            noti.getIcon(),
            color: iconColor,
          ),
        ),
        title: Text(
            noti.getText(localizations),
            style: const TextStyle(fontWeight: FontWeight.w500)
        ),
        subtitle: Text(
            noti.getTimeAgo(),
            style: const TextStyle(fontSize: 12)
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
        onTap: () => _controller.onNotificationTap(context, noti.postId, noti.type),
      ),
    );
  }
}