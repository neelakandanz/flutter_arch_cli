import '../../../models/project_config.dart';
import '../../../utils/string_utils.dart';

/// Generates the splash and onboarding features.
class StartupFeatureTemplates {
  const StartupFeatureTemplates._();

  // ── Splash ──────────────────────────────────────────────────────

  static Map<String, String> splash(ProjectConfig config) {
    final imports = <String>[
      "import 'package:get/get.dart';",
      '',
      "import '../../../app/routes/app_routes.dart';",
      if (config.hasFeature('onboarding')) ...[
        "import '../../../core/storage/local_storage.dart';",
        "import '../../../core/storage/storage_keys.dart';",
      ],
      if (config.hasAuth) "import '../../../core/services/auth_service.dart';",
    ];

    final onboardingCheck = config.hasFeature('onboarding')
        ? '''

    final storage = Get.find<LocalStorage>();
    final isFirstLaunch = storage.read<bool>(StorageKeys.isFirstLaunch) ?? true;
    if (isFirstLaunch) {
      await Get.offAllNamed<void>(AppRoutes.onboarding);
      return;
    }
'''
        : '';

    final destination = config.hasAuth
        ? '''

    final isAuthenticated = await Get.find<AuthService>().checkAuthStatus();
    await Get.offAllNamed<void>(
      isAuthenticated ? AppRoutes.${config.homeRoute} : AppRoutes.${config.authRoute},
    );
'''
        : '''

    await Get.offAllNamed<void>(AppRoutes.${config.homeRoute});
''';

    return {
      'lib/features/splash/bindings/splash_binding.dart': '''
import 'package:get/get.dart';

import '../controllers/splash_controller.dart';

class SplashBinding extends Bindings {
  @override
  void dependencies() {
    // Eager, not lazy: SplashView is a static branded screen that never reads
    // `controller`, so a lazy registration would never be resolved and the
    // controller's onReady() -- which routes the app away from the splash --
    // would never fire.
    Get.put<SplashController>(SplashController());
  }
}
''',
      'lib/features/splash/controllers/splash_controller.dart': '''
${imports.join('\n')}

/// Decides where the app lands on launch.
class SplashController extends GetxController {
  /// How long the branded splash stays visible before routing away.
  static const Duration minimumDisplay = Duration(milliseconds: 1500);

  @override
  void onReady() {
    super.onReady();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await Future<void>.delayed(minimumDisplay);
$onboardingCheck$destination  }
}
''',
      'lib/features/splash/views/splash_view.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_dimensions.dart';
import '../controllers/splash_controller.dart';

class SplashView extends GetView<SplashController> {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(AppDimensions.spacingXl),
              decoration: BoxDecoration(
                color: theme.colorScheme.onPrimary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppDimensions.radiusXxl),
              ),
              child: Icon(
                Icons.flutter_dash,
                size: AppDimensions.iconXl,
                color: theme.colorScheme.onPrimary,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingXl),
            Text(
              '${StringUtils.toTitleCase(config.projectName)}',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.onPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppDimensions.spacing3xl),
            SizedBox(
              height: 24,
              width: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  theme.colorScheme.onPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
''',
      'lib/features/splash/widgets/.gitkeep': '',
    };
  }

  // ── Onboarding ──────────────────────────────────────────────────

  static Map<String, String> onboarding(ProjectConfig config) {
    return {
      'lib/features/onboarding/bindings/onboarding_binding.dart': '''
import 'package:get/get.dart';

import '../controllers/onboarding_controller.dart';

class OnboardingBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<OnboardingController>(OnboardingController.new);
  }
}
''',
      'lib/features/onboarding/models/onboarding_page.dart': '''
import 'package:flutter/material.dart';

/// A single onboarding slide.
class OnboardingPage {
  const OnboardingPage({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;
}
''',
      'lib/features/onboarding/controllers/onboarding_controller.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/storage/local_storage.dart';
import '../../../core/storage/storage_keys.dart';
import '../models/onboarding_page.dart';

class OnboardingController extends GetxController {
  final pageController = PageController();

  /// TODO: Replace with your product's onboarding content.
  final List<OnboardingPage> pages = const [
    OnboardingPage(
      icon: Icons.rocket_launch_outlined,
      title: 'Welcome',
      subtitle: 'Everything you need, in one place.',
    ),
    OnboardingPage(
      icon: Icons.insights_outlined,
      title: 'Stay on top of things',
      subtitle: 'Track what matters with clear, focused insights.',
    ),
    OnboardingPage(
      icon: Icons.verified_user_outlined,
      title: 'Secure by default',
      subtitle: 'Your data is encrypted and stays yours.',
    ),
  ];

  final _currentIndex = 0.obs;
  int get currentIndex => _currentIndex.value;

  bool get isLastPage => currentIndex == pages.length - 1;

  void onPageChanged(int index) => _currentIndex.value = index;

  void next() {
    if (isLastPage) {
      finish();
      return;
    }
    pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  Future<void> finish() async {
    await Get.find<LocalStorage>().write(StorageKeys.isFirstLaunch, false);
    await Get.offAllNamed<void>(AppRoutes.${config.hasAuth ? config.authRoute : config.homeRoute});
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
''',
      'lib/features/onboarding/views/onboarding_view.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_dimensions.dart';
import '../../../shared/widgets/app_button.dart';
import '../controllers/onboarding_controller.dart';
import '../widgets/onboarding_page_view.dart';

class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Obx(
                () => TextButton(
                  onPressed: controller.isLastPage ? null : controller.finish,
                  child: Text(controller.isLastPage ? '' : 'Skip'),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: controller.pageController,
                onPageChanged: controller.onPageChanged,
                itemCount: controller.pages.length,
                itemBuilder: (context, index) =>
                    OnboardingPageView(page: controller.pages[index]),
              ),
            ),
            Obx(
              () => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  controller.pages.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.spacingXs,
                    ),
                    height: AppDimensions.spacingSm,
                    width: controller.currentIndex == index
                        ? AppDimensions.spacingXl
                        : AppDimensions.spacingSm,
                    decoration: BoxDecoration(
                      color: controller.currentIndex == index
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).dividerColor,
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusFull),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppDimensions.spacingXl),
              child: Obx(
                () => AppButton(
                  text: controller.isLastPage ? 'Get Started' : 'Next',
                  onPressed: controller.next,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
''',
      'lib/features/onboarding/widgets/onboarding_page_view.dart': '''
import 'package:flutter/material.dart';

import '../../../app/theme/app_dimensions.dart';
import '../models/onboarding_page.dart';

class OnboardingPageView extends StatelessWidget {
  const OnboardingPageView({super.key, required this.page});

  final OnboardingPage page;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(AppDimensions.spacingXxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            page.icon,
            size: 96,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: AppDimensions.spacingXxl),
          Text(
            page.title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingMd),
          Text(
            page.subtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}
''',
    };
  }
}
