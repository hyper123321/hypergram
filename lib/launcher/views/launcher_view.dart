// launcher/launcher_view.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:hyper_transition/hyper_transition.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

// Import các file/services cần thiết
import '/services/localization/applocalizations.dart';
import '/services/theme/themeprovider.dart';
import '/launcher/controllers/launcher_controller.dart';
import '/launcher/models/launcher_model.dart';
import 'package:hypergram/glassnavbar/views/main_nav_view.dart'; // Giả sử đây là MainTabs
import '/launcher/views/welcome_view.dart'; // <--- ĐÃ SỬA Ở ĐÂY: Thay thế selectlanguage.dart

// Widget gốc của ứng dụng
class LauncherApp extends StatefulWidget {
  final bool hasSeenOnboarding;
  const LauncherApp({Key? key, required this.hasSeenOnboarding})
      : super(key: key);

  // Cung cấp hàm static để các trang con có thể đổi ngôn ngữ
  static void setLocale(BuildContext context, Locale? newLocale) {
    LauncherController.setLocaleForContext(context, newLocale);
  }

  @override
  State<LauncherApp> createState() => _LauncherAppState();
}

class _LauncherAppState extends State<LauncherApp> {
  @override
  void initState() {
    super.initState();
    // Sử dụng context.read để gọi controller (vì đang ở initState)
    final launcherController = context.read<LauncherController>();

    // Tải ngôn ngữ đã lưu
    launcherController.loadLocale();

    // Thiết lập trình lắng nghe sự kiện nhấn vào thông báo
    launcherController.setupInteractedMessage();
  }

  @override
  Widget build(BuildContext context) {
    // Lắng nghe thay đổi từ các provider
    final themeProvider = context.watch<ThemeProvider>();
    final launcherController = context.watch<LauncherController>();

    // --- MÀU SẮC CHỦ ĐẠO & NỀN ---
    const fbBlue = Color(0xFF1877F2);
    // Light Mode: Pha 3% xanh vào trắng (97% trắng)
    final Color lightBackgroundColor =
    Color.alphaBlend(fbBlue.withOpacity(0.03), Colors.white);
    // Dark Mode: Pha 5% xanh vào đen
    final Color darkBackgroundColor =
    Color.alphaBlend(fbBlue.withOpacity(0.05), Colors.black);
    // ------------------------------

    const pageTransitionsTheme = PageTransitionsTheme(
      builders: {
        TargetPlatform.android: HyperTransitionsBuilder(),
      },
    );

    final ColorScheme lightColorScheme = ColorScheme.fromSeed(
      seedColor: fbBlue,
      primary: fbBlue,
      brightness: Brightness.light,
    );
    final ColorScheme darkColorScheme = ColorScheme.fromSeed(
      seedColor: fbBlue,
      primary: fbBlue,
      brightness: Brightness.dark,
    );

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        ColorScheme finalLightScheme = lightColorScheme;
        ColorScheme finalDarkScheme = darkColorScheme;

        return MaterialApp(
          title: 'Hypergram',
          debugShowCheckedModeBanner: false,
          themeMode: themeProvider.themeMode,
          locale: launcherController.locale, // Lấy locale từ controller

          // --- THEME SÁNG (LIGHT MODE) ---
          theme: ThemeData(
              useMaterial3: true,
              colorScheme: finalLightScheme,
              pageTransitionsTheme: pageTransitionsTheme,
              scaffoldBackgroundColor: lightBackgroundColor,
              appBarTheme: AppBarTheme(
                backgroundColor: lightBackgroundColor,
                surfaceTintColor: Colors.transparent,
              ),
              elevatedButtonTheme: ElevatedButtonThemeData(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: fbBlue,
                    foregroundColor: Colors.white,
                  ))),

          // --- THEME TỐI (DARK MODE) ---
          darkTheme: ThemeData(
              useMaterial3: true,
              colorScheme: finalDarkScheme,
              pageTransitionsTheme: pageTransitionsTheme,
              scaffoldBackgroundColor: darkBackgroundColor,
              appBarTheme: AppBarTheme(
                backgroundColor: darkBackgroundColor,
                surfaceTintColor: Colors.transparent,
              ),
              elevatedButtonTheme: ElevatedButtonThemeData(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: fbBlue,
                    foregroundColor: Colors.white,
                  ))),

          supportedLocales: const [
            Locale('vi', ''), Locale('en', ''), Locale('zh', ''),
            Locale('ko', ''), Locale('ja', ''), Locale('ru', ''), Locale('id', ''),
          ],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],

          // Logic điều hướng chính
          home: widget.hasSeenOnboarding
              ? const MainTabs() // Nếu đã xem onboarding, đi thẳng vào MainTabs
              : const WelcomeView(), // <--- ĐÃ SỬA Ở ĐÂY: Nếu chưa, đi vào WelcomeView (màn hình chào mừng)
        );
      },
    );
  }
}