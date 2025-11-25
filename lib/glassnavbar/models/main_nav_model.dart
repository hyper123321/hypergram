// launcher/models/main_nav_model.dart
import 'package:flutter/material.dart';

// Import các trang
import '../../launcher/views/home_view.dart';
import '../../follow/views/follow_view.dart';
import '../../profile/views/profile_view.dart';
// Import trang tin nhắn (Giả sử file messages.dart nằm trong thư mục messages)
import '../../messages/views/messages_view.dart';

class MainNavItem {
  final ValueKey key;
  final Widget page;
  final IconData icon;
  final String labelKey;

  MainNavItem({
    required this.key,
    required this.page,
    required this.icon,
    required this.labelKey,
  });
}

class MainNavModel {
  // Danh sách các Tab hiển thị ở Bottom Bar
  static final List<MainNavItem> items = [
    // Tab 1: Trang chủ
    MainNavItem(
      key: const ValueKey('HomePage'),
      page: const HomeView(),
      icon: Icons.home,
      labelKey: 'home',
    ),

    // Tab 2: Theo dõi
    MainNavItem(
      key: const ValueKey('FollowPage'),
      page: const FollowPage(),
      icon: Icons.group_outlined,
      labelKey: 'follow',
    ),

    // Tab 3: Nhắn tin (Đã chuyển xuống đây)
    MainNavItem(
      key: const ValueKey('MessagesPage'),
      page: const NhanTinPage(), // Class NhanTinPage từ file messages.dart
      icon: Icons.message_outlined,
      labelKey: 'messages', // TODO: Thêm key 'messages'="Tin nhắn" vào file ngôn ngữ
    ),

    // Tab 4: Trang cá nhân
    MainNavItem(
      key: const ValueKey('ProfilePage'),
      page: const ProfilePage(),
      icon: Icons.person_outline,
      labelKey: 'profile',
    ),
  ];
}