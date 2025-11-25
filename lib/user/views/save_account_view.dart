// save_account_view.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/save_account_controller.dart';

class SaveAccountPage extends StatelessWidget {
  final String uid;
  final String email;
  final String? passwordToSave;

  const SaveAccountPage({
    Key? key,
    required this.uid,
    required this.email,
    this.passwordToSave,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SaveAccountController(
          uid: uid,
          email: email,
          passwordToSave: passwordToSave
      )..fetchUserInfo(),
      child: const _SaveAccountView(),
    );
  }
}

class _SaveAccountView extends StatelessWidget {
  const _SaveAccountView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SaveAccountController>();
    final controllerRead = context.read<SaveAccountController>();

    final model = controller.model;

    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final colorScheme = Theme.of(context).colorScheme;

    final Color contentBoxColor = isLightMode
        ? Colors.white.withOpacity(0.7)
        : Colors.black.withOpacity(0.4);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // 1. LỚP NỀN ĐỘNG (ĐÃ TĂNG TỐC)
          const _AnimatedBackground(),

          // 2. NỘI DUNG CHÍNH
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),

                  // Avatar
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: contentBoxColor,
                    ),
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: colorScheme.primaryContainer,
                      backgroundImage: (model.avatarUrl != null && model.avatarUrl!.isNotEmpty)
                          ? NetworkImage(model.avatarUrl!)
                          : null,
                      child: (model.avatarUrl == null || model.avatarUrl!.isEmpty)
                          ? (model.isLoading
                          ? const CircularProgressIndicator()
                          : Icon(Icons.person, size: 50, color: colorScheme.onPrimaryContainer))
                          : null,
                    ),
                  ),
                  const SizedBox(height: 24),

                  const Text(
                    "Lưu thông tin đăng nhập?",
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        shadows: [Shadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))]
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: contentBoxColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      "Chúng tôi sẽ lưu thông tin đăng nhập cho ${model.username ?? controller.email}, để bạn không cần nhập lại lần sau.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: isLightMode ? Colors.grey[800] : Colors.grey[300],
                          fontSize: 16
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Nút Lưu
                  ElevatedButton(
                    onPressed: model.isLoading ? null : () => controllerRead.saveAccount(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 2,
                    ),
                    child: const Text("Lưu", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 16),

                  // Nút Bỏ qua
                  TextButton(
                    onPressed: () => controllerRead.skipSaving(context),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                      backgroundColor: contentBoxColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text("Lúc khác", style: TextStyle(fontSize: 16, color: colorScheme.onSurface)),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- WIDGET HIỆU ỨNG NỀN (ĐÃ TĂNG TỐC ĐỘ) ---
class _AnimatedBackground extends StatefulWidget {
  const _AnimatedBackground({Key? key}) : super(key: key);

  @override
  State<_AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<_AnimatedBackground>
    with TickerProviderStateMixin {
  late AnimationController _controller1;
  late AnimationController _controller2;

  @override
  void initState() {
    super.initState();
    // GIẢM THỜI GIAN = TĂNG TỐC ĐỘ
    // Từ 17s -> 8s
    _controller1 = AnimationController(
      duration: const Duration(seconds: 8),
      vsync: this,
    )..repeat();

    // Từ 23s -> 11s
    _controller2 = AnimationController(
      duration: const Duration(seconds: 11),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller1.dispose();
    _controller2.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final scaffoldBgColor = Theme.of(context).scaffoldBackgroundColor;

    final color1 = colorScheme.primary.withOpacity(0.25);
    final color2 = Colors.purpleAccent.withOpacity(0.2);
    final color3 = Colors.lightBlueAccent.withOpacity(0.2);

    return Stack(
      children: [
        Container(color: scaffoldBgColor),
        AnimatedBuilder(
          animation: _controller1,
          builder: (context, child) {
            final value = _controller1.value;
            final alignment = Alignment(
              math.cos(value * 2 * math.pi) * 0.7,
              math.sin(value * 2 * math.pi) * 0.4,
            );
            return Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: alignment,
                  radius: 1.5,
                  colors: [color1, Colors.transparent],
                  stops: const [0.0, 0.8],
                ),
              ),
            );
          },
        ),
        AnimatedBuilder(
          animation: _controller2,
          builder: (context, child) {
            final value = _controller2.value;
            final alignment = Alignment(
              -0.8 + (value * 1.6),
              -0.5 + (math.sin(value * math.pi) * 0.5),
            );
            return Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: alignment,
                  radius: 1.8,
                  colors: [color2, Colors.transparent],
                  stops: const [0.0, 0.7],
                ),
              ),
            );
          },
        ),
        AnimatedBuilder(
          animation: _controller1,
          builder: (context, child) {
            final value = _controller1.value;
            final alignment = Alignment(
              math.sin(value * 2 * math.pi) * 0.6,
              math.cos(value * 2 * math.pi) * 0.6,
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
        Container(color: scaffoldBgColor.withOpacity(0.3)),
      ],
    );
  }
}