// home_view.dart
import 'package:flutter/material.dart';
import '/post/views/list_post_view.dart';
import '/services/localization/applocalizations.dart';
import '/launcher/controllers/home_controller.dart'; // Import controller

class HomeView extends StatelessWidget {
  const HomeView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Khởi tạo controller
    final HomeController controller = HomeController();

    // Lấy thông tin về theme và ngôn ngữ
    final localizations = AppLocalizations.of(context);
    final brightness = Theme.of(context).brightness;
    final isLightMode = brightness == Brightness.light;

    // Logic về UI (như chọn logo) vẫn ở trong View
    final String logoAssetPath = isLightMode
        ? 'lib/assets/images/hypergram_logo_dark.png'
        : 'lib/assets/images/hypergram_logo_light.png';

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 135,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: Center(
            child: Image.asset(
              logoAssetPath,
              height: 66,
              errorBuilder: (context, error, stackTrace) {
                print("Lỗi tải logo: $error");
                return const Icon(Icons.image_not_supported_outlined);
              },
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, size: 28.0),
            // Ủy quyền hành động cho controller
            onPressed: () => controller.onTapCreatePost(context),
            tooltip: localizations.translate('createPostTooltip'),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined, size: 28.0),
            // Ủy quyền hành động cho controller
            onPressed: () => controller.navigateToNotifications(context),
            tooltip: localizations.translate('notificationsTooltip'),
          ),
          IconButton(
            icon: const Icon(Icons.message_outlined, size: 28.0),
            // Ủy quyền hành động cho controller
            onPressed: () => controller.navigateToMessages(context),
            tooltip: localizations.translate('messagesTooltip'),
          ),
        ],
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
      ),
      // Body không thay đổi, nó là một widget riêng biệt
      body: const PostList(),
    );
  }
}