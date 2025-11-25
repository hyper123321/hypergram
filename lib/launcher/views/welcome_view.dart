// welcome/welcome_view.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hypergram/options/views/options_view.dart';
import '/services/localization/stringextensions.dart';
import '/launcher/controllers/welcome_controller.dart';

// --- MAIN WIDGET ---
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

// --- MAIN PAGEVIEW WIDGET ---
class _WelcomePageView extends StatelessWidget {
  const _WelcomePageView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<WelcomeController>();

    return Scaffold(
      // Default white background as fallback
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 1. ANIMATED BACKGROUND LAYER (Positioned.fill to avoid layout errors)
          const Positioned.fill(
            child: _ChaoticBackground(),
          ),

          // 2. MAIN CONTENT
          PageView(
            controller: controller.pageController,
            physics: const NeverScrollableScrollPhysics(),
            children: const [
              _WelcomeSplashPage(),
              _LanguageSelectorInternalPage(),
            ],
          ),
        ],
      ),
    );
  }
}

// --- CHAOTIC AURORA BACKGROUND WIDGET ---
class _ChaoticBackground extends StatefulWidget {
  const _ChaoticBackground({Key? key}) : super(key: key);

  @override
  State<_ChaoticBackground> createState() => _ChaoticBackgroundState();
}

class _ChaoticBackgroundState extends State<_ChaoticBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 30),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final baseColor = Theme.of(context).scaffoldBackgroundColor;

    final color1 = colorScheme.primary.withOpacity(0.3);
    final color2 = Colors.purpleAccent.withOpacity(0.25);
    final color3 = Colors.lightBlueAccent.withOpacity(0.2);

    return Stack(
      children: [
        Container(color: baseColor),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final value = _controller.value;
            final alignment = Alignment(
              math.cos(value * 2 * math.pi) * 0.8,
              math.sin(value * 2 * math.pi) * 0.8,
            );
            return Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: alignment,
                  radius: 1.5,
                  colors: [color1, Colors.transparent],
                  stops: const [0.0, 0.7],
                  focal: alignment,
                  focalRadius: 0.1,
                ),
              ),
            );
          },
        ),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final value = _controller.value;
            final alignment = Alignment(
              math.sin(value * 2.0 * math.pi) * 0.9,
              math.cos(value * 3.0 * math.pi) * 0.7,
            );
            return Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: alignment,
                  radius: 1.8,
                  colors: [color2, Colors.transparent],
                  stops: const [0.0, 0.6],
                  focal: alignment,
                ),
              ),
            );
          },
        ),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final value = _controller.value;
            final alignment = Alignment(
              -math.cos(value * 2.5 * math.pi) * 0.6,
              -math.sin(value * 2.5 * math.pi) * 0.6,
            );
            return Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: alignment,
                  radius: 2.0,
                  colors: [color3, Colors.transparent],
                  stops: const [0.0, 1.0],
                ),
              ),
            );
          },
        ),
        Container(color: baseColor.withOpacity(0.2)),
      ],
    );
  }
}

// --- PAGE 1: WELCOME SPLASH SCREEN (FIXED LAYOUT ERROR) ---
class _WelcomeSplashPage extends StatelessWidget {
  const _WelcomeSplashPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final welcomeController = context.read<WelcomeController>();
    final screenWidth = MediaQuery.of(context).size.width;
    final colorScheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final isLightMode = brightness == Brightness.light;
    final String logoAssetPath = isLightMode
        ? 'lib/assets/images/hypergram_logo_dark.png'
        : 'lib/assets/images/hypergram_logo_light.png';

    return SafeArea(
      // FIX: Wrap Column in SizedBox.expand to fix Spacer() layout error
      child: SizedBox.expand(
        child: Column(
          children: [
            const Spacer(flex: 1),

            // LOGO
            SizedBox(
              width: screenWidth * 0.8,
              child: Image.asset(
                logoAssetPath,
                fit: BoxFit.contain,
              ),
            ),

            const Spacer(flex: 4),

            // NEXT BUTTON
            IconButton(
              icon: const Icon(Icons.arrow_circle_right_outlined),
              iconSize: 70.0,
              color: colorScheme.primary,
              onPressed: welcomeController.navigateToNextPage,
            ),

            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }
}

// --- PAGE 2: LANGUAGE SELECTOR ---
class _LanguageSelectorInternalPage extends StatelessWidget {
  const _LanguageSelectorInternalPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = context.read<WelcomeController>();
    final selectedLanguageCode =
        context.watch<WelcomeController>().selectedLanguageCode;
    final colorScheme = Theme.of(context).colorScheme;
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.7)
        : Colors.black.withOpacity(0.3);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: controller.navigateToPreviousPage,
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        ),
        title: Text(
            'welcomeSelectLanguage'.tr(context),
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  children: [
                    _buildLanguageTile(
                      context,
                      'systemLanguage'.tr(context),
                      'system',
                      Icons.settings_suggest,
                      selectedLanguageCode == 'system',
                      itemBackgroundColor,
                          () => controller.onLanguageSelected(context, 'system'),
                    ),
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
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  shape: const StadiumBorder(),
                ),
                onPressed: () => controller.onContinuePressed(context),
                child: Text('continue'.tr(context),
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
        border: isSelected ? Border.all(color: Theme.of(context).colorScheme.primary, width: 1) : null,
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