import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hypergram/launcher/views/launcher_view.dart';

import 'package:hypergram/main.dart';

import 'package:provider/provider.dart';
import '../lib/services/theme/themeprovider.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ---

void main() {
  testWidgets('App loads smoke test', (WidgetTester tester) async {
    // --- THAY ĐỔI 1: Giả lập SharedPreferences ---
    // Cần thiết cho Provider và logic Onboarding
    SharedPreferences.setMockInitialValues({});

    // --- THAY ĐỔI 2: Bọc MyApp trong Provider (giống main.dart) ---
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ThemeProvider(),
        // --- THAY ĐỔI 3: Cung cấp giá trị cho hasSeenOnboarding ---
        // Chúng ta giả định người dùng đã xem onboarding trong bài test này
        child: const LauncherApp(hasSeenOnboarding: true),
      ),
    );

    // --- THAY ĐỔI 4: Thay đổi nội dung test ---

    // Đợi 1 giây để các StreamBuilder (như Stream Auth) kịp tải
    await tester.pump(const Duration(seconds: 1));

    // Tìm một trong các icon trên AppBar của HomePage
    expect(find.byIcon(Icons.add_circle_outline), findsOneWidget);
    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
  });
}