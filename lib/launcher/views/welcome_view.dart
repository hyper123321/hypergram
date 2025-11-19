// welcome_view.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hypergram/options/views/options_view.dart';
import '/services/localization/stringextensions.dart';
import '/launcher/controllers/welcome_controller.dart';
import 'package:animate_gradient/animate_gradient.dart';

// --- WIDGET CHÍNH (CHA) ---
class WelcomeView extends StatelessWidget {
  const WelcomeView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => WelcomeController(),
      child: const _WelcomePageView(),
    );
  }
}

// --- WIDGET PAGEVIEW CHÍNH ---
class _WelcomePageView extends StatelessWidget {
  const _WelcomePageView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<WelcomeController>();

    return Scaffold(
      body: PageView(
        controller: controller.pageController,
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          // Trang 1: Màn hình chào mừng
          _WelcomeSplashPage(),

          // Trang 2: Màn hình chọn ngôn ngữ
          _LanguageSelectorInternalPage(),
        ],
      ),
    );
  }
}

// --- PAGE 1: MÀN HÌNH CHÀO MỪNG (DÙNG animate_gradient) ---
class _WelcomeSplashPage extends StatelessWidget {
  const _WelcomeSplashPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Lấy controller
    final controller = context.read<WelcomeController>();

    // Lấy thông tin kích thước và theme
    final screenWidth = MediaQuery.of(context).size.width;
    final colorScheme = Theme.of(context).colorScheme;
    final scaffoldBgColor = Theme.of(context).scaffoldBackgroundColor;
    final brightness = Theme.of(context).brightness;
    final isLightMode = brightness == Brightness.light;
    final String logoAssetPath = isLightMode
        ? 'lib/assets/images/hypergram_logo_dark.png'
        : 'lib/assets/images/hypergram_logo_light.png';

    // 1. MÀU SẮC
    final List<Color> primaryColors = [
      colorScheme.primary.withOpacity(0.6),
      Colors.purple.shade300.withOpacity(0.4),
      scaffoldBgColor,
    ];

    final List<Color> secondaryColors = [
      Colors.purple.shade300.withOpacity(0.4),
      scaffoldBgColor,
      colorScheme.primary.withOpacity(0.6),
    ];

    // 2. ANIMATE GRADIENT
    return AnimateGradient(
      primaryBeginGeometry: const AlignmentDirectional(0, 1),
      primaryEndGeometry: const AlignmentDirectional(0, 2),
      secondaryBeginGeometry: const AlignmentDirectional(2, 0),
      secondaryEndGeometry: const AlignmentDirectional(0, -0.8),
      textDirectionForGeometry: TextDirection.rtl,
      primaryColors: primaryColors,
      secondaryColors: secondaryColors,

      // Child là nội dung trang
      child: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 2),

            // 3. LOGO 80% CHIỀU RỘNG
            SizedBox(
              width: screenWidth * 0.8,
              child: Image.asset(
                logoAssetPath,
                fit: BoxFit.contain,
              ),
            ),

            const Spacer(flex: 3),

            // Nút "Next"
            IconButton(
              icon: const Icon(Icons.arrow_circle_right_outlined),
              iconSize: 60.0,
              color: colorScheme.primary,
              onPressed: controller.navigateToNextPage,
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

// --- PAGE 2: MÀN HÌNH CHỌN NGÔN NGỮ (ĐÃ CẬP NHẬT APPBAR) ---
class _LanguageSelectorInternalPage extends StatelessWidget {
  const _LanguageSelectorInternalPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Lấy controller
    final controller = context.read<WelcomeController>();
    final selectedLanguageCode =
        context.watch<WelcomeController>().selectedLanguageCode;

    final colorScheme = Theme.of(context).colorScheme;
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);

    return Scaffold(
      // 1. Áp dụng kiểu AppBar bạn muốn
      appBar: AppBar(
        // Giữ lại nút back thủ công vì đây là PageView
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: controller.navigateToPreviousPage,
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        ),
        // Sử dụng tiêu đề của trang này
        title: Text(
            'welcomeSelectLanguage'.tr(context),
            // --- CỠ CHỮ ĐÃ LÀ 18.0 ---
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
      ),
      // 2. Body
      body: SafeArea(
        top: false, // AppBar đã xử lý top safe area
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              // Tiêu đề đã được chuyển lên AppBar
              const SizedBox(height: 16), // Thêm khoảng cách nhỏ sau AppBar

              // ListView
              Expanded(
                child: ListView(
                  children: [
                    // Nút chọn ngôn ngữ hệ thống
                    _buildLanguageTile(
                      context,
                      'systemLanguage'.tr(context),
                      'system',
                      Icons.settings_suggest,
                      selectedLanguageCode == 'system',
                      itemBackgroundColor,
                          () => controller.onLanguageSelected(context, 'system'),
                    ),

                    // Danh sách các ngôn ngữ khác
                    ...OptionsPage.languageMap.entries.map((entry) {
                      return _buildLanguageTile(
                        context,
                        entry.value,
                        entry.key,
                        null,
                        selectedLanguageCode == entry.key,
                        itemBackgroundColor,
                            () => controller.onLanguageSelected(context, entry.key),
                      );
                    }).toList(),
                  ],
                ),
              ),

              // Nút "Tiếp tục"
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  shape: const StadiumBorder(),
                ),
                onPressed: () =>
                    controller.onContinuePressed(context),
                child: Text('continue'.tr(context),
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget helper để vẽ 1 ô chọn ngôn ngữ
  Widget _buildLanguageTile(
      BuildContext context,
      String title,
      String langCode,
      IconData? icon,
      bool isSelected,
      Color itemBackgroundColor,
      VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8.0),
      decoration: BoxDecoration(
        color: itemBackgroundColor,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: ListTile(
        leading: Icon(icon ?? Icons.language),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        trailing: isSelected
            ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
            : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
        onTap: onTap,
      ),
    );
  }
}