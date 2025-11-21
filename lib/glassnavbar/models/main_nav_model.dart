// main_nav_model.dart
import 'package:flutter/material.dart';

// Import các trang của bạn
import '/launcher/views/home_view.dart';
import '/search/views/search_view.dart';
import '/follow/views/follow_view.dart';
import '/profile/views/profile_view.dart';

// Định nghĩa cấu trúc cho 1 mục (item) trên thanh điều hướng
class MainNavItem {
  final ValueKey key;
  final Widget page;
  final IconData icon;
  final String labelKey; // Key để lấy bản dịch

  MainNavItem({
    required this.key,
    required this.page,
    required this.icon,
    required this.labelKey,
  });
}

// Lớp chứa dữ liệu tĩnh cho thanh điều hướng
class MainNavModel {
  // Danh sách các trang/tab được quản lý tập trung
  static final List<MainNavItem> items = [
    MainNavItem(
      key: const ValueKey('HomePage'),
      page: const HomeView(),
      icon: Icons.home,
      labelKey: 'home',
    ),
    MainNavItem(
      key: const ValueKey('SearchPage'),
      page: const SearchPage(),
      icon: Icons.search,
      labelKey: 'search',
    ),
    MainNavItem(
      key: const ValueKey('FollowPage'),
      page: const FollowPage(),
      icon: Icons.group_outlined,
      labelKey: 'follow',
    ),
    MainNavItem(
      key: const ValueKey('ProfilePage'),
      page: const ProfilePage(),
      icon: Icons.person_outline,
      labelKey: 'profile',
    ),
  ];
}