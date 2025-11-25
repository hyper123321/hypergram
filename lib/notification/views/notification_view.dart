import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/services/localization/applocalizations.dart';

import '../controllers/notification_controller.dart';
import '../models/notification_model.dart';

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

    // Màu nền item
    final Color readColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05); // Đã đọc (nhạt/chìm)
    final Color unreadColor = isLightMode ? Colors.blue.withOpacity(0.08) : Colors.blue.withOpacity(0.2); // Chưa đọc (nổi bật nhẹ)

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
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnapshot) {
          if (!authSnapshot.hasData) {
            return const Center(child: Text("Vui lòng đăng nhập."));
          }

          return StreamBuilder<QuerySnapshot>(
            stream: _controller.getNotificationsStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return _buildEmptyView();
              }

              // --- SẮP XẾP DỮ LIỆU ---
              // Hàm này sẽ trả về list: [Chưa đọc 1, Chưa đọc 2, ..., Đã đọc 1, Đã đọc 2...]
              final List<NotificationModel> notifications = _controller.sortNotifications(snapshot.data!.docs);

              return RefreshIndicator(
                onRefresh: () async { await Future.delayed(const Duration(seconds: 1)); setState(() {}); },
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: notifications.length,
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                  itemBuilder: (context, index) {
                    final noti = notifications[index];

                    // Chọn màu nền dựa trên trạng thái đọc
                    final bgColor = noti.isRead ? readColor : unreadColor;

                    return _buildNotificationItem(context, noti, bgColor, localizations);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyView() {
    return RefreshIndicator(
      onRefresh: () async { await Future.delayed(const Duration(seconds: 1)); },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.3),
          const Center(child: Text("Bạn chưa có thông báo nào.", style: TextStyle(color: Colors.grey, fontSize: 16))),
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
        // Viền nhẹ cho tin chưa đọc để nổi bật hơn
        border: !noti.isRead
            ? Border.all(color: Theme.of(context).colorScheme.primary.withOpacity(0.3), width: 1)
            : null,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: iconColor.withOpacity(0.15),
          child: Icon(noti.getIcon(), color: iconColor, size: 22),
        ),
        title: Text(
          noti.getText(localizations),
          style: TextStyle(
            // Tin chưa đọc thì in đậm, đã đọc thì chữ thường
            fontWeight: noti.isRead ? FontWeight.normal : FontWeight.bold,
            fontSize: 14,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(
            noti.getTimeAgo(),
            style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ),
        onTap: () => _controller.onNotificationTap(context, noti),
      ),
    );
  }
}