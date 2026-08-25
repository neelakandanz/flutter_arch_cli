import '../../utils/string_utils.dart';

/// Generates all files for the features/ layer.
class FeatureTemplates {
  const FeatureTemplates._();

  static Map<String, String> generate({required String projectName}) {
    return {
      ..._authFeature(projectName),
      ..._dashboardFeature(projectName),
      ..._simpleFeature('employees', projectName, hasServices: true),
      ..._simpleFeature('attendance', projectName),
      ..._simpleFeature('payroll', projectName),
      ..._simpleFeature('leave', projectName),
      ..._simpleFeature('recruitment', projectName),
      ..._simpleFeature('reports', projectName),
    };
  }

  // ── Authentication Feature ──────────────────────────────────

  static Map<String, String> _authFeature(String projectName) {
    const f = 'authentication';
    final className = StringUtils.toPascalCase(f);
    return {
      'lib/features/$f/bindings/auth_binding.dart': '''
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';

class AuthBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthController>(() => AuthController());
  }
}
''',
      'lib/features/$f/controllers/auth_controller.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/services/auth_service.dart';

class AuthController extends GetxController {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  final _isLoading = false.obs;
  bool get isLoading => _isLoading.value;

  final _obscurePassword = true.obs;
  bool get obscurePassword => _obscurePassword.value;

  void togglePasswordVisibility() => _obscurePassword.toggle();

  Future<void> login() async {
    if (!formKey.currentState!.validate()) return;

    _isLoading.value = true;
    try {
      // TODO: Call your auth API here
      final authService = Get.find<AuthService>();
      await authService.saveTokens(accessToken: 'dummy_token');
      Get.offAllNamed(AppRoutes.dashboard);
    } catch (e) {
      Get.snackbar('Error', 'Login failed: \$e',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      _isLoading.value = false;
    }
  }

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
''',
      'lib/features/$f/views/login_view.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../core/validators/form_validators.dart';
import '../controllers/auth_controller.dart';

class LoginView extends GetView<AuthController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: controller.formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 64,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Welcome Back',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sign in to continue',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),
                  AppTextField(
                    controller: controller.emailController,
                    label: 'Email',
                    hint: 'Enter your email',
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: Icons.email_outlined,
                    validator: FormValidators.email,
                  ),
                  const SizedBox(height: 16),
                  Obx(() => AppTextField(
                    controller: controller.passwordController,
                    label: 'Password',
                    hint: 'Enter your password',
                    obscureText: controller.obscurePassword,
                    prefixIcon: Icons.lock_outlined,
                    suffixIcon: IconButton(
                      icon: Icon(
                        controller.obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: controller.togglePasswordVisibility,
                    ),
                    validator: FormValidators.password,
                  )),
                  const SizedBox(height: 24),
                  Obx(() => AppButton(
                    text: 'Sign In',
                    onPressed: controller.login,
                    isLoading: controller.isLoading,
                  )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
''',
      'lib/features/$f/widgets/.gitkeep': '',
      'lib/features/$f/models/.gitkeep': '',
      'lib/features/$f/routes/.gitkeep': '',
    };
  }

  // ── Dashboard Feature ───────────────────────────────────────

  static Map<String, String> _dashboardFeature(String projectName) {
    const f = 'dashboard';
    return {
      'lib/features/$f/bindings/dashboard_binding.dart': '''
import 'package:get/get.dart';

import '../controllers/dashboard_controller.dart';

class DashboardBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<DashboardController>(() => DashboardController());
  }
}
''',
      'lib/features/$f/controllers/dashboard_controller.dart': '''
import 'package:get/get.dart';

class DashboardController extends GetxController {
  final _selectedIndex = 0.obs;
  int get selectedIndex => _selectedIndex.value;

  void changeTab(int index) => _selectedIndex.value = index;

  @override
  void onInit() {
    super.onInit();
    // TODO: Load dashboard data
  }
}
''',
      'lib/features/$f/views/dashboard_view.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/dashboard_controller.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () {},
          ),
        ],
      ),
      body: const Center(
        child: Text('Dashboard Content'),
      ),
      bottomNavigationBar: Obx(() => NavigationBar(
        selectedIndex: controller.selectedIndex,
        onDestinationSelected: controller.changeTab,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Employees'),
          NavigationDestination(icon: Icon(Icons.access_time_outlined), selectedIcon: Icon(Icons.access_time_filled), label: 'Attendance'),
          NavigationDestination(icon: Icon(Icons.more_horiz), selectedIcon: Icon(Icons.more_horiz), label: 'More'),
        ],
      )),
    );
  }
}
''',
      'lib/features/$f/widgets/.gitkeep': '',
      'lib/features/$f/models/.gitkeep': '',
    };
  }

  // ── Simple Feature (scaffold only) ──────────────────────────

  static Map<String, String> _simpleFeature(
    String featureName,
    String projectName, {
    bool hasServices = false,
  }) {
    final className = StringUtils.toPascalCase(featureName);
    final result = <String, String>{
      'lib/features/$featureName/bindings/${featureName}_binding.dart': '''
import 'package:get/get.dart';

import '../controllers/${featureName}_controller.dart';

class ${className}Binding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<${className}Controller>(() => ${className}Controller());
  }
}
''',
      'lib/features/$featureName/controllers/${featureName}_controller.dart': '''
import 'package:get/get.dart';

class ${className}Controller extends GetxController {
  @override
  void onInit() {
    super.onInit();
    // TODO: Initialize $featureName data
  }
}
''',
      'lib/features/$featureName/views/${featureName}_view.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/${featureName}_controller.dart';

class ${className}View extends GetView<${className}Controller> {
  const ${className}View({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('${StringUtils.toTitleCase(featureName)}')),
      body: const Center(
        child: Text('${StringUtils.toTitleCase(featureName)} View'),
      ),
    );
  }
}
''',
      'lib/features/$featureName/widgets/.gitkeep': '',
      'lib/features/$featureName/models/.gitkeep': '',
    };

    if (hasServices) {
      result['lib/features/$featureName/services/.gitkeep'] = '';
    }

    return result;
  }
}
