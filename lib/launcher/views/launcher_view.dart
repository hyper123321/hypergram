// launcher/views/launcher_view.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:hyper_transition/hyper_transition.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '/services/localization/applocalizations.dart';
import '/services/theme/themeprovider.dart';
import '../controllers/launcher_controller.dart';
import '../models/launcher_model.dart';
import '../../glassnavbar/views/main_nav_view.dart';
import '../../launcher/views/welcome_view.dart';
import '../../main.dart'; // Import để lấy navigatorKey

class LauncherApp extends StatefulWidget {
  final bool hasSeenOnboarding;
  const LauncherApp({Key? key, required this.hasSeenOnboarding})
      : super(key: key);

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
    final launcherController = context.read<LauncherController>();
    launcherController.loadLocale();

    // Gọi setupInteractedMessage (không cần context nữa vì dùng GlobalKey)
    launcherController.setupInteractedMessage();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final launcherController = context.watch<LauncherController>();

    const fbBlue = Color(0xFF1877F2);
    final Color lightBackgroundColor = Color.alphaBlend(fbBlue.withOpacity(0.03), Colors.white);
    final Color darkBackgroundColor = Color.alphaBlend(fbBlue.withOpacity(0.05), Colors.black);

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
          // --- GÁN NAVIGATOR KEY TẠI ĐÂY ---
          navigatorKey: navigatorKey,
          // --------------------------------

          title: 'Hypergram',
          debugShowCheckedModeBanner: false,
          themeMode: themeProvider.themeMode,
          locale: launcherController.locale,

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

          home: widget.hasSeenOnboarding
              ? const MainTabs()
              : const WelcomeView(),
        );
      },
    );
  }
}