import 'package:flutter/material.dart';
import '../../post/views/list_post_view.dart';
import '/services/localization/applocalizations.dart';
import '../controllers/home_controller.dart';
import '../../search/views/search_view.dart';

class HomeView extends StatelessWidget {
  const HomeView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final HomeController controller = HomeController();
    final localizations = AppLocalizations.of(context);
    final isLightMode = Theme.of(context).brightness == Brightness.light;

    final String logoAssetPath = isLightMode
        ? 'lib/assets/images/hypergram_logo_dark.png'
        : 'lib/assets/images/hypergram_logo_light.png';

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 135,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: Center(child: Image.asset(logoAssetPath, height: 66)),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, size: 28.0),
            onPressed: () => controller.onTapCreatePost(context),
            tooltip: localizations.translate('createPostTooltip'),
          ),

          // --- NÚT THÔNG BÁO (HIỆN BADGE CHƯA ĐỌC) ---
          StreamBuilder<int>(
            stream: controller.unreadNotificationCountStream,
            builder: (context, snapshot) {
              int unreadCount = snapshot.data ?? 0;
              String labelText = unreadCount > 99 ? '99+' : unreadCount.toString();

              return IconButton(
                onPressed: () => controller.navigateToNotifications(context),
                tooltip: localizations.translate('notificationsTooltip'),
                icon: Badge(
                  isLabelVisible: unreadCount > 0, // Chỉ hiện khi có tin chưa đọc
                  label: Text(labelText),
                  backgroundColor: Colors.red,
                  textColor: Colors.white,
                  child: const Icon(Icons.notifications_outlined, size: 28.0),
                ),
              );
            },
          ),
          // --------------------------------------------

          IconButton(
            icon: const Icon(Icons.search, size: 28.0),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const SearchPage()));
            },
            tooltip: localizations.translate('search'),
          ),
        ],
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
      ),
      body: const PostList(),
    );
  }
}