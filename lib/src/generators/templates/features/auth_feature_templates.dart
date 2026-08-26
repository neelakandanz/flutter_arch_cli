import '../../../models/project_config.dart';

/// Generates the authentication feature (login, register, forgot password).
///
/// The screens cross-link only to the ones that were actually selected, so a
/// login-only project has no dead "Sign up" link.
class AuthFeatureTemplates {
  const AuthFeatureTemplates._();

  static const _dir = 'lib/features/authentication';

  // ── Login ───────────────────────────────────────────────────────

  static Map<String, String> login(ProjectConfig config) {
    final hasRegister = config.hasFeature('register');
    final hasForgot = config.hasFeature('forgot_password');

    final forgotLink = hasForgot
        ? '''
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: controller.goToForgotPassword,
                      child: const Text('Forgot password?'),
                    ),
                  ),
'''
        : '                  const SizedBox(height: AppDimensions.spacingLg),\n';

    final registerLink = hasRegister
        ? '''
                  const SizedBox(height: AppDimensions.spacingLg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text("Don't have an account?"),
                      TextButton(
                        onPressed: controller.goToRegister,
                        child: const Text('Sign up'),
                      ),
                    ],
                  ),
'''
        : '';

    final navigationMethods = <String>[
      if (hasForgot)
        '''
  void goToForgotPassword() => Get.toNamed<void>(AppRoutes.forgotPassword);
''',
      if (hasRegister)
        '''
  void goToRegister() => Get.toNamed<void>(AppRoutes.register);
''',
    ].join();

    return {
      '$_dir/bindings/login_binding.dart': '''
import 'package:get/get.dart';

import '../controllers/login_controller.dart';

class LoginBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LoginController>(LoginController.new);
  }
}
''',
      '$_dir/controllers/login_controller.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/services/auth_service.dart';

class LoginController extends GetxController {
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
      // TODO: Replace with your real sign-in request.
      await Future<void>.delayed(const Duration(milliseconds: 600));

      await Get.find<AuthService>().saveTokens(accessToken: 'demo_token');
      await Get.offAllNamed<void>(AppRoutes.${config.homeRoute});
    } catch (error) {
      Get.snackbar(
        'Sign in failed',
        '\$error',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      _isLoading.value = false;
    }
  }
$navigationMethods
  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
''',
      '$_dir/views/login_view.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_dimensions.dart';
import '../../../core/validators/form_validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../controllers/login_controller.dart';

class LoginView extends GetView<LoginController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.spacingXl),
            child: Form(
              key: controller.formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 64,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: AppDimensions.spacingXl),
                  Text(
                    'Welcome back',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingSm),
                  Text(
                    'Sign in to continue',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacing3xl),
                  AppTextField(
                    controller: controller.emailController,
                    label: 'Email',
                    hint: 'Enter your email',
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: Icons.email_outlined,
                    validator: FormValidators.email,
                  ),
                  const SizedBox(height: AppDimensions.spacingLg),
                  Obx(
                    () => AppTextField(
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
                    ),
                  ),
$forgotLink                  Obx(
                    () => AppButton(
                      text: 'Sign In',
                      onPressed: controller.login,
                      isLoading: controller.isLoading,
                    ),
                  ),
$registerLink                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
''',
      '$_dir/widgets/.gitkeep': '',
      '$_dir/models/.gitkeep': '',
    };
  }

  // ── Register ────────────────────────────────────────────────────

  static Map<String, String> register(ProjectConfig config) {
    return {
      '$_dir/bindings/register_binding.dart': '''
import 'package:get/get.dart';

import '../controllers/register_controller.dart';

class RegisterBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<RegisterController>(RegisterController.new);
  }
}
''',
      '$_dir/controllers/register_controller.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/services/auth_service.dart';

class RegisterController extends GetxController {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  final _isLoading = false.obs;
  bool get isLoading => _isLoading.value;

  final _obscurePassword = true.obs;
  bool get obscurePassword => _obscurePassword.value;

  void togglePasswordVisibility() => _obscurePassword.toggle();

  String? validateConfirmPassword(String? value) {
    if (value != passwordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  Future<void> register() async {
    if (!formKey.currentState!.validate()) return;

    _isLoading.value = true;
    try {
      // TODO: Replace with your real sign-up request.
      await Future<void>.delayed(const Duration(milliseconds: 600));

      await Get.find<AuthService>().saveTokens(accessToken: 'demo_token');
      await Get.offAllNamed<void>(AppRoutes.${config.homeRoute});
    } catch (error) {
      Get.snackbar(
        'Sign up failed',
        '\$error',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      _isLoading.value = false;
    }
  }

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }
}
''',
      '$_dir/views/register_view.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_dimensions.dart';
import '../../../core/validators/form_validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../controllers/register_controller.dart';

class RegisterView extends GetView<RegisterController> {
  const RegisterView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.spacingXl),
          child: Form(
            key: controller.formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Get started',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingXl),
                AppTextField(
                  controller: controller.nameController,
                  label: 'Full name',
                  hint: 'Enter your name',
                  prefixIcon: Icons.person_outline,
                  textCapitalization: TextCapitalization.words,
                  validator: (value) =>
                      FormValidators.required(value, 'Full name'),
                ),
                const SizedBox(height: AppDimensions.spacingLg),
                AppTextField(
                  controller: controller.emailController,
                  label: 'Email',
                  hint: 'Enter your email',
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: Icons.email_outlined,
                  validator: FormValidators.email,
                ),
                const SizedBox(height: AppDimensions.spacingLg),
                Obx(
                  () => AppTextField(
                    controller: controller.passwordController,
                    label: 'Password',
                    hint: 'Create a password',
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
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingLg),
                Obx(
                  () => AppTextField(
                    controller: controller.confirmPasswordController,
                    label: 'Confirm password',
                    hint: 'Re-enter your password',
                    obscureText: controller.obscurePassword,
                    prefixIcon: Icons.lock_outlined,
                    validator: controller.validateConfirmPassword,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingXl),
                Obx(
                  () => AppButton(
                    text: 'Create Account',
                    onPressed: controller.register,
                    isLoading: controller.isLoading,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingLg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Already have an account?'),
                    TextButton(
                      onPressed: Get.back<void>,
                      child: const Text('Sign in'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
''',
    };
  }

  // ── Forgot password ─────────────────────────────────────────────

  static Map<String, String> forgotPassword(ProjectConfig config) {
    return {
      '$_dir/bindings/forgot_password_binding.dart': '''
import 'package:get/get.dart';

import '../controllers/forgot_password_controller.dart';

class ForgotPasswordBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ForgotPasswordController>(ForgotPasswordController.new);
  }
}
''',
      '$_dir/controllers/forgot_password_controller.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ForgotPasswordController extends GetxController {
  final emailController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  final _isLoading = false.obs;
  bool get isLoading => _isLoading.value;

  final _emailSent = false.obs;
  bool get emailSent => _emailSent.value;

  Future<void> sendResetLink() async {
    if (!formKey.currentState!.validate()) return;

    _isLoading.value = true;
    try {
      // TODO: Replace with your real password-reset request.
      await Future<void>.delayed(const Duration(milliseconds: 600));
      _emailSent.value = true;
    } catch (error) {
      Get.snackbar(
        'Could not send reset link',
        '\$error',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      _isLoading.value = false;
    }
  }

  @override
  void onClose() {
    emailController.dispose();
    super.onClose();
  }
}
''',
      '$_dir/views/forgot_password_view.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_dimensions.dart';
import '../../../core/validators/form_validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../controllers/forgot_password_controller.dart';

class ForgotPasswordView extends GetView<ForgotPasswordController> {
  const ForgotPasswordView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.spacingXl),
          child: Obx(
            () => controller.emailSent
                ? const _ResetLinkSent()
                : _ResetForm(controller: controller),
          ),
        ),
      ),
    );
  }
}

class _ResetForm extends StatelessWidget {
  const _ResetForm({required this.controller});

  final ForgotPasswordController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Form(
      key: controller.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Forgot your password?',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingSm),
          Text(
            'Enter the email linked to your account and we will send you a '
            'reset link.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: AppDimensions.spacingXxl),
          AppTextField(
            controller: controller.emailController,
            label: 'Email',
            hint: 'Enter your email',
            keyboardType: TextInputType.emailAddress,
            prefixIcon: Icons.email_outlined,
            validator: FormValidators.email,
          ),
          const SizedBox(height: AppDimensions.spacingXl),
          Obx(
            () => AppButton(
              text: 'Send Reset Link',
              onPressed: controller.sendResetLink,
              isLoading: controller.isLoading,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResetLinkSent extends StatelessWidget {
  const _ResetLinkSent();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.mark_email_read_outlined,
          size: 72,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: AppDimensions.spacingXl),
        Text(
          'Check your inbox',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingSm),
        Text(
          'We sent you a link to reset your password.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: AppDimensions.spacingXxl),
        AppButton(
          text: 'Back to Sign In',
          isOutlined: true,
          onPressed: Get.back<void>,
        ),
      ],
    );
  }
}
''',
    };
  }
}
