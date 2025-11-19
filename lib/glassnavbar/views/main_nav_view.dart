// main_nav_view.dart (thay thế cho barglass.dart)
import 'dart:ui'; // Cần cho BackdropFilter
import 'package:flutter/material.dart';
import 'package:animations/animations.dart';
import 'package:provider/provider.dart';

import '/services/localization/applocalizations.dart';
// KHÔNG CẦN import 'glassnav.dart'; NỮA
import '/glassnavbar/controllers/main_nav_controller.dart'; // Import Controller
import '/glassnavbar/models/main_nav_model.dart'; // Import Model

class MainTabs extends StatelessWidget {
  const MainTabs({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Cung cấp Controller cho cây widget con
    return ChangeNotifierProvider(
      create: (_) => MainNavController(),
      child: const _MainTabsView(),
    );
  }
}

// Widget nội bộ, là một StatefulWidget để quản lý TickerProvider
class _MainTabsView extends StatefulWidget {
  const _MainTabsView({Key? key}) : super(key: key);

  @override
  State<_MainTabsView> createState() => _MainTabsViewState();
}

class _MainTabsViewState extends State<_MainTabsView> with TickerProviderStateMixin {
  late MainNavController controller;

  @override
  void initState() {
    super.initState();
    // Lấy controller và khởi tạo nó với TickerProvider (vsync: this)
    controller = context.read<MainNavController>();
    controller.init(this);
  }

  @override
  Widget build(BuildContext context) {
    // Lấy controller và lắng nghe thay đổi
    final controller = context.watch<MainNavController>();
    // Lấy dữ liệu từ Model
    final navItems = MainNavModel.items;

    final localizations = AppLocalizations.of(context);
    final safeAreaBottom = MediaQuery.of(context).padding.bottom;
    final isLightMode = Theme.of(context).brightness == Brightness.light;

    return Scaffold(
      body: Stack(
        children: [
          // LỚP 1: NỘI DUNG TRANG
          PageTransitionSwitcher(
            duration: const Duration(milliseconds: 300),
            reverse: controller.reverse, // Lấy từ controller
            transitionBuilder: (Widget child, Animation<double> primaryAnimation,
                Animation<double> secondaryAnimation) {
              return SharedAxisTransition(
                animation: primaryAnimation,
                secondaryAnimation: secondaryAnimation,
                transitionType: SharedAxisTransitionType.horizontal,
                child: child,
              );
            },
            // Lấy trang từ model, theo index từ controller
            child: navItems[controller.selectedIndex].page,
          ),

          // LỚP 2: THANH ĐIỀU HƯỚNG BẰNG KÍNH
          Align(
            alignment: Alignment.bottomCenter,
            child: _buildGlassBottomBar(
                context, controller, navItems, localizations, safeAreaBottom, isLightMode),
          ),
        ],
      ),
    );
  }

  // Hàm build UI, nhận controller và model làm tham số
  Widget _buildGlassBottomBar(
      BuildContext context,
      MainNavController controller,
      List<MainNavItem> navItems,
      AppLocalizations localizations,
      double safeAreaBottom,
      bool isLightMode) {

    // (Toàn bộ biến màu sắc và kích thước của bạn giữ nguyên)
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final double screenWidth = MediaQuery.of(context).size.width;
    final double horizontalPadding = screenWidth * 0.03;
    final double bottomFloatingPadding = (screenWidth * 0.015);
    final double pillWidth = screenWidth - (horizontalPadding * 2);
    final double tabWidth = pillWidth / navItems.length; // Tính tabWidth động
    final double barBlur = 10.0;
    final Color glassBarBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.5)
        : Colors.black.withOpacity(0.5);
    final Color glassBarBorderColor = isLightMode
        ? Colors.black.withOpacity(0.1)
        : Colors.white.withOpacity(0.3);
    final Color overallShadowColor = Colors.black.withOpacity(0.2);
    final Color pillBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.7)
        : Colors.white.withOpacity(0.15);
    final Color pillBorderColor = Colors.white.withOpacity(0.3);
    final Color pillShadowColor = Colors.black.withOpacity(0.2);
    final Color selectedContentColor = colorScheme.primary;
    final Color unselectedContentColor = isLightMode
        ? Colors.black.withOpacity(0.6)
        : Colors.white.withOpacity(0.7);
    final Color contentShadowColor = Colors.black.withOpacity(0.3);

    return Padding(
      padding: EdgeInsets.only(bottom: safeAreaBottom),
      child: Padding(
        padding: EdgeInsets.only(
          left: horizontalPadding,
          right: horizontalPadding,
          bottom: bottomFloatingPadding,
        ),
        child: GestureDetector(
          // Ủy quyền mọi sự kiện cho controller
          onPanStart: (details) => controller.onPanStart(details),
          onPanUpdate: (details) => controller.onPanUpdate(details, tabWidth),
          onPanEnd: (details) => controller.onPanEnd(details),

          child: ClipRRect(
            borderRadius: BorderRadius.circular(30.0),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: barBlur, sigmaY: barBlur),
              child: Container(
                height: 60,
                decoration: BoxDecoration(
                  color: glassBarBackgroundColor,
                  borderRadius: BorderRadius.circular(30.0),
                  border: Border.all(color: glassBarBorderColor, width: 1.0),
                  boxShadow: [
                    BoxShadow(
                      color: overallShadowColor,
                      blurRadius: 15.0,
                      spreadRadius: 2.0,
                      offset: const Offset(0, 0),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // "Pill" (viên thuốc) chỉ báo
                    Positioned(
                      // Lấy vị trí từ controller
                      left: tabWidth * controller.currentPosition,
                      width: tabWidth,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: AnimatedScale(
                          // Lấy trạng thái "nhấn" từ controller
                          scale: controller.isPressed ? 1.15 : 1.0,
                          duration: const Duration(milliseconds: 150),
                          curve: Curves.easeOut,
                          child: Container(
                            height: 40,
                            width: tabWidth - 16,
                            decoration: BoxDecoration(
                              color: pillBackgroundColor,
                              borderRadius: BorderRadius.circular(20.0),
                              border: Border.all(
                                  color: pillBorderColor, width: 0.5),
                              boxShadow: [
                                BoxShadow(
                                  color: pillShadowColor,
                                  blurRadius: 10.0,
                                  spreadRadius: 1.0,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Hàng chứa các nút
                    Material(
                      color: Colors.transparent,
                      child: Row(
                        // Dựng (build) các nút từ model
                        children: navItems.asMap().entries.map((entry) {
                          final int index = entry.key;
                          final MainNavItem item = entry.value;

                          // Sử dụng GlassNavItem (đã được tích hợp bên dưới)
                          return GlassNavItem(
                            label: localizations.translate(item.labelKey),
                            icon: item.icon,
                            isSelected: controller.selectedIndex == index,
                            onTap: () => controller.onItemTapped(index),
                            onTapDown: controller.onPressDown,
                            onTapUp: controller.onPressUp,
                            selectedColor: selectedContentColor,
                            unselectedColor: unselectedContentColor,
                            shadowColor: contentShadowColor,
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ======================================================================
// NỘI DUNG TỪ FILE GLASSNAV.DART ĐƯỢC DÁN VÀO ĐÂY
// ======================================================================

class GlassNavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onTapDown;
  final VoidCallback onTapUp;
  final Color selectedColor;
  final Color unselectedColor;
  final Color shadowColor;

  const GlassNavItem({
    Key? key,
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    required this.onTapDown,
    required this.onTapUp,
    required this.selectedColor,
    required this.unselectedColor,
    required this.shadowColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final Color currentColor = isSelected ? selectedColor : unselectedColor;

    const Offset textShadowOffset = Offset(0.5, 0.5);
    const double textShadowBlurRadius = 1.5;

    final List<Shadow> activeShadows = isSelected ? [
      Shadow(
        color: shadowColor.withOpacity(0.5),
        blurRadius: textShadowBlurRadius,
        offset: textShadowOffset,
      ),
    ] : [];

    return Expanded(
      child: InkWell(
        onTap: onTap,
        onTapDown: (_) => onTapDown(),
        onTapUp: (_) => onTapUp(),
        onTapCancel: () => onTapUp(),
        borderRadius: BorderRadius.circular(30.0),
        child: SizedBox( // Đã thay Container bằng SizedBox
          height: double.infinity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              isSelected
                  ? Stack(
                children: [
                  Positioned(
                    left: textShadowOffset.dx,
                    top: textShadowOffset.dy,
                    child: Icon(
                      icon,
                      color: shadowColor.withOpacity(0.5),
                      size: 24,
                    ),
                  ),
                  Icon(icon, color: currentColor, size: 24),
                ],
              )
                  : Icon(icon, color: currentColor, size: 24),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: currentColor,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  fontSize: 12,
                  shadows: activeShadows,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}