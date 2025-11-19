// home_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/user/views/login_view.dart';
import '/user/views/register_view.dart';
import '/messages/messages.dart';
import '/post/views/create_post_view.dart';
import 'package:hypergram/notification/views/notification_vỉew.dart';
import '/services/localization/applocalizations.dart';

class HomeController {
  // --- LOGIC CHÍNH KHI NHẤN NÚT "TẠO BÀI ĐĂNG" ---
  void onTapCreatePost(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // 1. Đã đăng nhập: Điều hướng đến trang tạo bài
      _navigateToCreatePost(context);
    } else {
      // 2. Chưa đăng nhập: Hiển thị bottom sheet yêu cầu đăng nhập
      _showLoginRequiredSheet(context);
    }
  }

  // --- CÁC HÀM ĐIỀU HƯỚNG (NAVIGATION) ---
  void navigateToNotifications(BuildContext context) {
    Navigator.push(
        context, MaterialPageRoute(builder: (context) => const NotiPage()));
  }

  void navigateToMessages(BuildContext context) {
    Navigator.push(
        context, MaterialPageRoute(builder: (context) => const NhanTinPage()));
  }

  void _navigateToCreatePost(BuildContext context) {
    Navigator.push(
        context, MaterialPageRoute(builder: (context) => const CreatePostPage()));
  }

  void _navigateToLogin(BuildContext context) {
    Navigator.pop(context); // Đóng bottom sheet
    Navigator.push(
        context, MaterialPageRoute(builder: (context) => const Login()));
  }

  void _navigateToRegister(BuildContext context) {
    Navigator.pop(context); // Đóng bottom sheet
    Navigator.push(
        context, MaterialPageRoute(builder: (context) => const Register()));
  }

  // --- LOGIC HIỂN THỊ BOTTOM SHEET ---
  void _showLoginRequiredSheet(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final horizontalPadding = screenWidth * 0.03;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return Padding(
          padding:
          EdgeInsets.only(bottom: MediaQuery.of(sheetContext).padding.bottom),
          child: Padding(
            padding: EdgeInsets.only(
              left: horizontalPadding,
              right: horizontalPadding,
              bottom: (screenWidth * 0.03),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(sheetContext).cardColor,
                borderRadius: BorderRadius.circular(16.0),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16.0),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(2.0),
                      ),
                    ),
                    Center(
                      child: Text(
                        localizations.translate('loginRequiredToPost'),
                        textAlign: TextAlign.center,
                        style: Theme.of(sheetContext)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                              shape: const StadiumBorder(),
                              elevation: 0,
                            ),
                            onPressed: () => _navigateToLogin(sheetContext), // Gọi hàm từ controller
                            child: Text(localizations.translate('login'),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 16)),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                              shape: const StadiumBorder(),
                              elevation: 0,
                            ),
                            onPressed: () => _navigateToRegister(sheetContext), // Gọi hàm từ controller
                            child: Text(localizations.translate('register'),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 16)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16.0),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}