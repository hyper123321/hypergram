import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hypergram/services/localization/stringextensions.dart';
// import 'package:url_launcher/url_launcher.dart';

class AboutView extends StatefulWidget {
  const AboutView({Key? key}) : super(key: key);

  @override
  State<AboutView> createState() => _AboutViewState();
}

class _AboutViewState extends State<AboutView> {
  // Future<void> _launchURL(String url) async {
  //   final Uri uri = Uri.parse(url);
  //   if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
  //     // Could not launch the URL
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final String logoAssetPath = isLightMode
        ? 'lib/assets/images/hypergram_logo_dark.png'
        : 'lib/assets/images/hypergram_logo_light.png';
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.8)
        : Colors.black.withOpacity(0.5);

    return Scaffold(
      body: Stack(
        children: [
          const _ChaoticBackground(),
          Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: Text('about'.tr(context),
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 18.0)),
              centerTitle: true,
              backgroundColor: Colors.transparent,
              elevation: 0,
            ),
            body: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              children: [
                const SizedBox(height: 75),
                Center(
                  child: Image.asset(
                    logoAssetPath,
                    height: 110,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.info_outline, size: 110),
                  ),
                ),
                const SizedBox(height: 180),
                
                _buildInfoTile(
                  context: context,
                  itemBackgroundColor: itemBackgroundColor,
                  icon: Icons.info_outline,
                  title: 'about_description'.tr(context),
                ),
                _buildInfoTile(
                  context: context,
                  itemBackgroundColor: itemBackgroundColor,
                  icon: Icons.developer_mode_outlined,
                  title: 'developer'.tr(context),
                  value: 'Hyper Channel',
                ),
                _buildInfoTile(
                  context: context,
                  itemBackgroundColor: itemBackgroundColor,
                  icon: Icons.developer_mode_outlined,
                  title: 'Đồng nhà phát triển',
                  value: 'Dương Đình Sĩ',
                ),
                _buildInfoTile(
                  context: context,
                  itemBackgroundColor: itemBackgroundColor,
                  icon: Icons.code_outlined,
                  title: 'github'.tr(context),
                  value: 'Hypergram',
                  onTap: () {
                    // _launchURL('https://github.com/your-repo/hypergram');
                    print("Navigate to GitHub"); 
                  },
                ),
                _buildInfoTile(
                  context: context,
                  itemBackgroundColor: itemBackgroundColor,
                  icon: Icons.tag_outlined,
                  title: 'about_version'.tr(context),
                  value: '1.0.0',
                ),
                _buildInfoTile(
                  context: context,
                  itemBackgroundColor: itemBackgroundColor,
                  icon: Icons.calendar_today_outlined,
                  title: 'releaseDate'.tr(context),
                  value: 'Tháng 12 năm 2025',
                ),
                 const SizedBox(height: 20),
                 const Center(
                  child: Text(
                    '© 2025 Hypergram. All rights reserved.',
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile({
    required BuildContext context,
    required Color itemBackgroundColor,
    required IconData icon,
    required String title,
    String? value,
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10.0),
      decoration: BoxDecoration(
        color: itemBackgroundColor,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        trailing: value != null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(value, style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)),
                  if (onTap != null) const SizedBox(width: 8),
                  if (onTap != null) const Icon(Icons.open_in_new, size: 16),
                ],
              )
            : (onTap != null ? const Icon(Icons.open_in_new, size: 16) : null),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      ),
    );
  }
}

// --- CHAOTIC AURORA BACKGROUND WIDGET (from welcome_view.dart) ---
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
