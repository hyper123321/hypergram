// login_view.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '/services/localization/stringextensions.dart';
import '/user/controllers/login_controller.dart'; // Import controller
import '/user/models/login_model.dart'; // Import model

class Login extends StatelessWidget {
  const Login({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LoginController(),
      child: const _LoginView(),
    );
  }
}

class _LoginView extends StatefulWidget {
  const _LoginView({Key? key}) : super(key: key);

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  @override
  void initState() {
    super.initState();
    context.read<LoginController>().init();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LoginController>(
      builder: (context, controller, child) {
        Widget currentView;
        if (controller.isLoading) {
          currentView = const Center(child: CircularProgressIndicator());
        } else if (controller.selectedAccount != null) {
          currentView = _buildPasswordOnlyView(context, controller, controller.selectedAccount!);
        } else if (controller.showEmailForm) {
          currentView = _buildEmailPasswordView(context, controller);
        } else {
          currentView = _buildAccountListView(context, controller);
        }

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: _buildAppBar(context, controller),
          body: currentView,
        );
      },
    );
  }

  AppBar _buildAppBar(BuildContext context, LoginController controller) {
    String title = 'login'.tr(context);
    bool showBackButton = Navigator.canPop(context);

    if (controller.selectedAccount != null) {
      showBackButton = true;
    }
    else if (controller.showEmailForm && controller.savedAccounts.isNotEmpty) {
      showBackButton = true;
    }

    return AppBar(
      title: Text(title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)),
      centerTitle: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      elevation: 1.0,
      leading: showBackButton
          ? IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () {
          if (controller.selectedAccount != null) {
            controller.goToList();
          } else if (controller.showEmailForm && controller.savedAccounts.isNotEmpty) {
            controller.goToList();
          } else {
            Navigator.pop(context);
          }
        },
      )
          : null,
      automaticallyImplyLeading: false,
    );
  }

  Widget _buildEmailPasswordView(BuildContext context, LoginController controller) {
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);
    final colorScheme = Theme.of(context).colorScheme;
    final String logoAssetPath = isLightMode
        ? 'lib/assets/images/hypergram_logo_dark.png'
        : 'lib/assets/images/hypergram_logo_light.png';

    final controllerRead = context.read<LoginController>();

    return ListView(
      padding: const EdgeInsets.all(24.0),
      children: [
        const SizedBox(height: 30),
        Center(
          child: Image.asset(
            logoAssetPath,
            height: 100,
            errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.image_not_supported_outlined),
          ),
        ),
        const SizedBox(height: 50),
        Form(
          key: controller.formKey,
          child: Column(
            children: [
              TextFormField(
                controller: controller.emailController,
                decoration: InputDecoration(
                  labelText: 'email'.tr(context),
                  prefixIcon: const Icon(Icons.email_outlined),
                  filled: true,
                  fillColor: itemBackgroundColor,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: BorderSide.none),
                  errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: const BorderSide(color: Colors.redAccent, width: 1)),
                  focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
                ),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: (value) => controllerRead.validateEmail(context, value),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller.passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'password'.tr(context),
                  prefixIcon: const Icon(Icons.lock_outline),
                  filled: true,
                  fillColor: itemBackgroundColor,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: BorderSide.none),
                  errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: const BorderSide(color: Colors.redAccent, width: 1)),
                  focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
                ),
                textInputAction: TextInputAction.done,
                onEditingComplete: controller.isLoading ? null : () => controllerRead.signIn(context),
                validator: (value) => controllerRead.validatePassword(context, value),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: CheckboxListTile(
                title: Text("Lưu thông tin"),
                value: controller.rememberMe,
                onChanged: (bool? newValue) {
                  controllerRead.onSaveInfoTapped(context, newValue);
                },
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                activeColor: colorScheme.primary,
              ),
            ),
            TextButton(
              onPressed: controller.isLoading
                  ? null
                  : () {
                controllerRead.navigateToForgetPassword(context);
              },
              child: Text('forgotPassword'.tr(context)),
            ),
          ],
        ),

        const SizedBox(height: 24),

        ElevatedButton(
          onPressed: controller.isLoading
              ? null
              : () => controllerRead.signIn(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
            minimumSize: const Size(double.infinity, 50),
            padding: const EdgeInsets.symmetric(vertical: 12),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
          ),
          child: controller.isLoading
              ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2))
              : Text('login'.tr(context)),
        ),

        const SizedBox(height: 32),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('noAccount'.tr(context)),
            TextButton(
              onPressed: controller.isLoading
                  ? null
                  : () => controllerRead.navigateToRegister(context),
              child: Text('register'.tr(context),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ],
    );
  }

  // --- GIAO DIỆN 2: DANH SÁCH TÀI KHOẢN (ĐÃ SỬA GIAO DIỆN DELETE MENU) ---
  Widget _buildAccountListView(BuildContext context, LoginController controller) {
    final controllerRead = context.read<LoginController>();

    // Lấy biến màu sắc cho BottomSheet
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);
    // Màu nền cho item trong sheet (hơi khác màu nền chính một chút để nổi bật)
    final Color sheetItemColor = isLightMode ? Colors.grey[100]! : Colors.grey[850]!;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: controller.savedAccounts.length,
              itemBuilder: (context, index) {
                final account = controller.savedAccounts[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12.0),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    onTap: () => controllerRead.selectAccount(account),
                    leading: CircleAvatar(
                      radius: 20,
                      backgroundImage: (account.avatarUrl != null
                          ? NetworkImage(account.avatarUrl!)
                          : null)
                      as ImageProvider?,
                      child: (account.avatarUrl == null)
                          ? const Icon(Icons.person)
                          : null,
                    ),
                    title: Text(
                      account.username ?? 'Unnamed User',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(account.email),
                    trailing: IconButton(
                      icon: const Icon(Icons.more_vert),
                      onPressed: () {

                        // --- SỬA GIAO DIỆN BOTTOM SHEET TẠI ĐÂY ---
                        showModalBottomSheet(
                          context: context,
                          backgroundColor: Colors.transparent, // Nền trong suốt
                          isScrollControlled: true,
                          builder: (sheetContext) {
                            final double bottomPadding = MediaQuery.of(sheetContext).padding.bottom;

                            return Padding(
                              // Padding để tạo hiệu ứng floating
                              padding: EdgeInsets.only(
                                  bottom: bottomPadding,
                                  left: 12,
                                  right: 12
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Theme.of(sheetContext).cardColor,
                                  borderRadius: BorderRadius.circular(16.0), // Bo tròn 16
                                ),
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Thanh handle nhỏ
                                    Container(
                                      width: 40, height: 4,
                                      margin: const EdgeInsets.only(bottom: 16.0),
                                      decoration: BoxDecoration(
                                          color: Colors.grey.shade400,
                                          borderRadius: BorderRadius.circular(2.0)
                                      ),
                                    ),

                                    // Tiêu đề tùy chọn (nếu muốn)
                                    // Text("Tùy chọn", style: ...),
                                    // const SizedBox(height: 8),

                                    // Option: Xóa tài khoản (trong khung bo tròn riêng biệt)
                                    Container(
                                      decoration: BoxDecoration(
                                        color: sheetItemColor, // Màu nền item khác màu nền sheet
                                        borderRadius: BorderRadius.circular(12.0),
                                      ),
                                      child: ListTile(
                                        leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                        title: const Text(
                                          'Xóa tài khoản này', // TODO: Dịch 'deleteAccount'
                                          style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12.0),
                                        ),
                                        onTap: () {
                                          Navigator.pop(sheetContext);
                                          controllerRead.deleteSavedAccount(account.uid);
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                        // --- KẾT THÚC SỬA ---

                      },
                    ),
                  ),
                );
              },
            ),
          ),

          const Divider(height: 32),

          OutlinedButton(
            onPressed: controller.isLoading
                ? null
                : () => controllerRead.unselectAccount(),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
            ),
            child: const Text("Đăng nhập bằng tài khoản khác"),
          ),

          const SizedBox(height: 16),

          OutlinedButton(
            onPressed: controller.isLoading
                ? null
                : () => controllerRead.navigateToRegister(context),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
            ),
            child: Text('registerAccount'.tr(context)),
          ),
        ],
      ),
    );
  }


  Widget _buildPasswordOnlyView(BuildContext context, LoginController controller, SavedAccount account) {
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);
    final colorScheme = Theme.of(context).colorScheme;
    final controllerRead = context.read<LoginController>();

    return ListView(
      padding: const EdgeInsets.all(24.0),
      children: [
        const SizedBox(height: 30),
        CircleAvatar(
          radius: 40,
          backgroundImage: (account.avatarUrl != null
              ? NetworkImage(account.avatarUrl!)
              : null)
          as ImageProvider?,
          child: (account.avatarUrl == null)
              ? const Icon(Icons.person, size: 40)
              : null,
        ),
        const SizedBox(height: 12),
        Text(
          account.username ?? 'Unnamed User',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          account.email,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 40),
        Form(
          key: controller.formKey,
          child: Column(
            children: [
              TextFormField(
                controller: controller.passwordController,
                obscureText: true,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'password'.tr(context),
                  prefixIcon: const Icon(Icons.lock_outline),
                  filled: true,
                  fillColor: itemBackgroundColor,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: BorderSide.none),
                  errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: const BorderSide(color: Colors.redAccent, width: 1)),
                  focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
                ),
                textInputAction: TextInputAction.done,
                onEditingComplete: controller.isLoading
                    ? null
                    : () => controllerRead.signIn(context),
                validator: (value) =>
                    controllerRead.validatePassword(context, value),
              ),
            ],
          ),
        ),

        const SizedBox(height: 32),

        ElevatedButton(
          onPressed: controller.isLoading
              ? null
              : () => controllerRead.signIn(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
            minimumSize: const Size(double.infinity, 50),
            padding: const EdgeInsets.symmetric(vertical: 12),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
          ),
          child: controller.isLoading
              ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2))
              : Text('login'.tr(context)),
        ),
      ],
    );
  }
}