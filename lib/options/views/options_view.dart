// options_view.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '/services/localization/applocalizations.dart';
import '/services/theme/themeprovider.dart';

import '/options/controllers/options_controller.dart';
import '/options/models/options_model.dart';

class OptionsPage extends StatefulWidget {
  const OptionsPage({Key? key}) : super(key: key);

  // Giữ lại static map để tương thích ngược nếu có file khác gọi trực tiếp
  static const Map<String, String> languageMap = OptionsModel.languageMap;

  @override
  State<OptionsPage> createState() => _OptionsPageState();
}

class _OptionsPageState extends State<OptionsPage> {
  late OptionsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = OptionsController();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final currentLangCode = Localizations.localeOf(context).languageCode;

    final colorScheme = Theme.of(context).colorScheme;
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          localizations.translate('options'),
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
      ),
      body: StreamBuilder<User?>( 
        stream: _controller.authStateChanges,
        builder: (context, snapshot) {
          final bool isLoggedIn = snapshot.hasData;

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            children: [
              // 1. NGÔN NGỮ
              _buildOptionTile(
                context,
                icon: Icons.language_outlined,
                title: localizations.translate('language'),
                trailingText: OptionsModel.languageMap[currentLangCode] ?? 'N/A',
                itemBackgroundColor: itemBackgroundColor,
                colorScheme: colorScheme,
                onTap: () => _showLanguageSheet(context),
              ),

              // 2. GIAO DIỆN (THEME)
              _buildOptionTile(
                context,
                icon: Icons.brightness_6_outlined,
                title: localizations.translate('appTheme'),
                trailingText: _getThemeName(themeProvider.themeMode, localizations),
                itemBackgroundColor: itemBackgroundColor,
                colorScheme: colorScheme,
                onTap: () => _showThemeSheet(context, themeProvider),
              ),

              // 3. TRỢ GIÚP
              _buildOptionTile(
                context,
                icon: Icons.help_outline,
                title: localizations.translate('help'),
                itemBackgroundColor: itemBackgroundColor,
                colorScheme: colorScheme,
                onTap: () => _controller.navigateToHelp(context),
              ),

              // 4. VỀ ỨNG DỤNG
              _buildOptionTile(
                context,
                icon: Icons.info_outline,
                title: localizations.translate('about'),
                itemBackgroundColor: itemBackgroundColor,
                colorScheme: colorScheme,
                onTap: () => _controller.navigateToAbout(context),
              ),

              // 5. LIÊN HỆ
              _buildOptionTile(
                context,
                icon: Icons.contact_support_outlined,
                title: localizations.translate('contact'),
                itemBackgroundColor: itemBackgroundColor,
                colorScheme: colorScheme,
                onTap: () => _controller.navigateToContact(context),
              ),

              // 6. ĐĂNG XUẤT / ĐĂNG NHẬP
              if (isLoggedIn)
                _buildAuthTile(
                  context,
                  icon: Icons.logout_outlined,
                  title: localizations.translate('logout'),
                  color: colorScheme.error,
                  itemBackgroundColor: itemBackgroundColor,
                  onTap: () => _showLogoutSheet(context),
                )
              else
                Column(
                  children: [
                    _buildAuthTile(
                      context,
                      icon: Icons.login,
                      title: localizations.translate('login'),
                      color: colorScheme.primary,
                      itemBackgroundColor: itemBackgroundColor,
                      onTap: () => _controller.navigateToLogin(context),
                    ),
                    _buildAuthTile(
                      context,
                      icon: Icons.person_add_alt_1_outlined,
                      title: localizations.translate('register'),
                      color: colorScheme.primary,
                      itemBackgroundColor: itemBackgroundColor,
                      onTap: () => _controller.navigateToRegister(context),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  // --- UI HELPERS ---

  String _getThemeName(ThemeMode mode, AppLocalizations localizations) {
    if (mode == ThemeMode.light) return localizations.translate('lightTheme');
    if (mode == ThemeMode.dark) return localizations.translate('darkTheme');
    return localizations.translate('systemTheme');
  }

  Widget _buildOptionTile(
      BuildContext context, {
        required IconData icon,
        required String title,
        String? trailingText,
        required Color itemBackgroundColor,
        required ColorScheme colorScheme,
        required VoidCallback onTap,
      }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10.0),
      decoration: BoxDecoration(
        color: itemBackgroundColor,
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (trailingText != null)
              Text(trailingText, style: TextStyle(color: colorScheme.onSurfaceVariant)),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_ios, size: 14),
          ],
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
        onTap: onTap,
      ),
    );
  }

  Widget _buildAuthTile(
      BuildContext context, {
        required IconData icon,
        required String title,
        required Color color,
        required Color itemBackgroundColor,
        required VoidCallback onTap,
      }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10.0),
      decoration: BoxDecoration(
        color: itemBackgroundColor,
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(title, style: TextStyle(color: color)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
        onTap: onTap,
      ),
    );
  }

  // --- BOTTOM SHEETS ---

  Future<void> _showLanguageSheet(BuildContext context) async {
    final localizations = AppLocalizations.of(context);
    // ... (Lấy biến theme/size tương tự) ...

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return _buildSheetContainer(
          sheetContext,
          title: localizations.translate('language'),
          child: Column(
            children: OptionsModel.languageMap.entries.map((entry) {
              final langCode = entry.key;
              final title = entry.value;
              final isSelected = Localizations.localeOf(context).languageCode == langCode;
              final isSupported = _controller.isLanguageSupported(langCode);

              return _buildLanguageTile(
                sheetContext,
                title,
                langCode,
                isSelected,
                isSupported,
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildLanguageTile(BuildContext context, String title, String langCode, bool isSelected, bool isSupported) {
    final localizations = AppLocalizations.of(context);
    String displayTitle = isSupported ? title : "$title (${localizations.translate('notSupported')})";

    return ListTile(
      title: Text(
        displayTitle,
        style: TextStyle(color: isSupported ? Theme.of(context).textTheme.bodyLarge?.color : Colors.grey),
      ),
      trailing: isSelected ? const Icon(Icons.check, color: Colors.blue) : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
      onTap: () {
        if (isSupported) {
          _controller.changeLanguage(context, langCode);
          Navigator.pop(context);
        } else {
          Navigator.pop(context);
          _showNotSupportedSheet(context);
        }
      },
    );
  }

  Future<void> _showThemeSheet(BuildContext context, ThemeProvider themeProvider) async {
    final localizations = AppLocalizations.of(context);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return _buildSheetContainer(
          sheetContext,
          title: localizations.translate('selectTheme'),
          child: Column(
            children: [
              _buildThemeTile(sheetContext, Icons.light_mode_outlined, 'lightTheme', ThemeMode.light, themeProvider),
              _buildThemeTile(sheetContext, Icons.dark_mode_outlined, 'darkTheme', ThemeMode.dark, themeProvider),
              _buildThemeTile(sheetContext, Icons.settings_suggest_outlined, 'systemTheme', ThemeMode.system, themeProvider),
            ].expand((widget) => [widget, const SizedBox(height: 10)]).toList()..removeLast(),
          ),
        );
      },
    );
  }

  Widget _buildThemeTile(BuildContext context, IconData icon, String titleKey, ThemeMode mode, ThemeProvider provider) {
    final localizations = AppLocalizations.of(context);
    return ListTile(
      leading: Icon(icon),
      title: Text(localizations.translate(titleKey)),
      trailing: provider.themeMode == mode ? const Icon(Icons.check, color: Colors.blue) : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
      onTap: () {
        _controller.changeTheme(context, mode);
        Navigator.pop(context);
      },
    );
  }

  Future<void> _showLogoutSheet(BuildContext context) async {
    final localizations = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return _buildSheetContainer(
          sheetContext,
          title: localizations.translate('logoutConfirm'),
          child: Column(
            children: [
              Text(localizations.translate('logoutConfirmMessage'), textAlign: TextAlign.center),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        backgroundColor: colorScheme.primaryContainer,
                        foregroundColor: colorScheme.onPrimaryContainer,
                      ),
                      onPressed: () => Navigator.pop(sheetContext),
                      child: Text(localizations.translate('no')),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        backgroundColor: colorScheme.error,
                        foregroundColor: colorScheme.onError,
                      ),
                      onPressed: () async {
                        Navigator.pop(sheetContext);
                        try {
                          await _controller.signOut(context);
                        } catch (e) {
                          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(localizations.translate('logoutFailed'))));
                        }
                      },
                      child: Text(localizations.translate('yes')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showNotSupportedSheet(BuildContext context) async {
    final localizations = AppLocalizations.of(context);
    showModalBottomSheet<void>(
        context: context,
        builder: (BuildContext sheetContext) {
          return _buildSheetContainer(
            sheetContext,
            title: localizations.translate('notification'),
            child: Column(
              children: [
                Text(localizations.translate('languageNotSupportedMessage'), textAlign: TextAlign.center),
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                  ),
                  onPressed: () => Navigator.pop(sheetContext),
                  child: Text(localizations.translate('ok')),
                ),
              ],
            ),
          );
        });
  }

  Widget _buildSheetContainer(BuildContext context, {required String title, required Widget child}) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      child: Container(
        margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16.0),
        ),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(2.0))),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}
