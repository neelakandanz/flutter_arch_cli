import '../models/add_on.dart';
import '../models/feature.dart';

/// A named bundle of features and add-ons offered as a one-keypress starting
/// point in the `create` wizard.
class Preset {
  const Preset({
    required this.id,
    required this.title,
    required this.description,
    required this.featureIds,
    required this.addOnIds,
  });

  final String id;
  final String title;
  final String description;
  final Set<String> featureIds;
  final Set<String> addOnIds;

  /// Whether this preset lets the user hand-pick features and add-ons.
  bool get isCustom => id == 'custom';

  @override
  String toString() => title;
}

/// The single source of truth for everything the `create` command can
/// generate: presets, screen features, and infrastructure add-ons.
///
/// The wizard, the CLI flags, and [ProjectGenerator] all read from here, so a
/// new option only ever needs to be declared once.
class Catalog {
  const Catalog._();

  // ── Features ────────────────────────────────────────────────────

  /// Splash screen that resolves the correct landing route on launch.
  static const splash = Feature(
    id: 'splash',
    title: 'Splash Screen',
    description: 'Branded launch screen that routes based on auth state',
    group: 'Startup',
    routes: [
      FeatureRoute(
        name: 'splash',
        path: '/splash',
        view: 'SplashView',
        viewFile: 'features/splash/views/splash_view.dart',
        binding: 'SplashBinding',
        bindingFile: 'features/splash/bindings/splash_binding.dart',
      ),
    ],
  );

  /// Intro carousel shown once on first launch.
  static const onboarding = Feature(
    id: 'onboarding',
    title: 'Onboarding Slides',
    description: 'Swipeable intro pages, shown only on first launch',
    group: 'Startup',
    routes: [
      FeatureRoute(
        name: 'onboarding',
        path: '/onboarding',
        view: 'OnboardingView',
        viewFile: 'features/onboarding/views/onboarding_view.dart',
        binding: 'OnboardingBinding',
        bindingFile: 'features/onboarding/bindings/onboarding_binding.dart',
      ),
    ],
  );

  /// Email + password sign-in screen.
  static const login = Feature(
    id: 'login',
    title: 'Login',
    description: 'Email and password sign-in with validation',
    group: 'Authentication',
    routes: [
      FeatureRoute(
        name: 'login',
        path: '/login',
        view: 'LoginView',
        viewFile: 'features/authentication/views/login_view.dart',
        binding: 'LoginBinding',
        bindingFile: 'features/authentication/bindings/login_binding.dart',
      ),
    ],
  );

  /// Account creation screen.
  static const register = Feature(
    id: 'register',
    title: 'Register / Sign Up',
    description: 'Account creation form with password confirmation',
    group: 'Authentication',
    dependsOn: {'login'},
    routes: [
      FeatureRoute(
        name: 'register',
        path: '/register',
        view: 'RegisterView',
        viewFile: 'features/authentication/views/register_view.dart',
        binding: 'RegisterBinding',
        bindingFile: 'features/authentication/bindings/register_binding.dart',
      ),
    ],
  );

  /// Password recovery request screen.
  static const forgotPassword = Feature(
    id: 'forgot_password',
    title: 'Forgot Password',
    description: 'Password reset request with success state',
    group: 'Authentication',
    dependsOn: {'login'},
    routes: [
      FeatureRoute(
        name: 'forgotPassword',
        path: '/forgot-password',
        view: 'ForgotPasswordView',
        viewFile: 'features/authentication/views/forgot_password_view.dart',
        binding: 'ForgotPasswordBinding',
        bindingFile:
            'features/authentication/bindings/forgot_password_binding.dart',
      ),
    ],
  );

  /// Landing screen after sign-in.
  static const home = Feature(
    id: 'home',
    title: 'Home',
    description: 'Landing screen with pull-to-refresh and summary cards',
    group: 'Main',
    routes: [
      FeatureRoute(
        name: 'home',
        path: '/home',
        view: 'HomeView',
        viewFile: 'features/home/views/home_view.dart',
        binding: 'HomeBinding',
        bindingFile: 'features/home/bindings/home_binding.dart',
      ),
    ],
    tab: FeatureTab(
      label: 'Home',
      icon: 'Icons.home_outlined',
      selectedIcon: 'Icons.home',
      view: 'HomeView',
      viewFile: 'features/home/views/home_view.dart',
      controller: 'HomeController',
      controllerFile: 'features/home/controllers/home_controller.dart',
      order: 0,
    ),
  );

  /// Bottom-navigation shell hosting the selected tab features.
  static const mainShell = Feature(
    id: 'main_shell',
    title: 'Bottom Navigation Shell',
    description: 'Tab shell that hosts Home, Notifications, Profile, Settings',
    group: 'Main',
    dependsOn: {'home'},
    routes: [
      FeatureRoute(
        name: 'main',
        path: '/main',
        view: 'MainView',
        viewFile: 'features/main/views/main_view.dart',
        binding: 'MainBinding',
        bindingFile: 'features/main/bindings/main_binding.dart',
      ),
    ],
  );

  /// User profile with edit and sign-out.
  static const profile = Feature(
    id: 'profile',
    title: 'Profile',
    description: 'User profile with editable fields and sign-out',
    group: 'Main',
    routes: [
      FeatureRoute(
        name: 'profile',
        path: '/profile',
        view: 'ProfileView',
        viewFile: 'features/profile/views/profile_view.dart',
        binding: 'ProfileBinding',
        bindingFile: 'features/profile/bindings/profile_binding.dart',
      ),
    ],
    tab: FeatureTab(
      label: 'Profile',
      icon: 'Icons.person_outline',
      selectedIcon: 'Icons.person',
      view: 'ProfileView',
      viewFile: 'features/profile/views/profile_view.dart',
      controller: 'ProfileController',
      controllerFile: 'features/profile/controllers/profile_controller.dart',
      order: 2,
    ),
  );

  /// App preferences screen.
  static const settings = Feature(
    id: 'settings',
    title: 'Settings',
    description: 'Theme mode, language, and notification preferences',
    group: 'Main',
    routes: [
      FeatureRoute(
        name: 'settings',
        path: '/settings',
        view: 'SettingsView',
        viewFile: 'features/settings/views/settings_view.dart',
        binding: 'SettingsBinding',
        bindingFile: 'features/settings/bindings/settings_binding.dart',
      ),
    ],
    tab: FeatureTab(
      label: 'Settings',
      icon: 'Icons.settings_outlined',
      selectedIcon: 'Icons.settings',
      view: 'SettingsView',
      viewFile: 'features/settings/views/settings_view.dart',
      controller: 'SettingsController',
      controllerFile: 'features/settings/controllers/settings_controller.dart',
      order: 3,
    ),
  );

  /// In-app notification inbox.
  static const notifications = Feature(
    id: 'notifications',
    title: 'Notifications',
    description: 'Notification inbox with read/unread state',
    group: 'Main',
    routes: [
      FeatureRoute(
        name: 'notifications',
        path: '/notifications',
        view: 'NotificationsView',
        viewFile: 'features/notifications/views/notifications_view.dart',
        binding: 'NotificationsBinding',
        bindingFile:
            'features/notifications/bindings/notifications_binding.dart',
      ),
    ],
    tab: FeatureTab(
      label: 'Alerts',
      icon: 'Icons.notifications_outlined',
      selectedIcon: 'Icons.notifications',
      view: 'NotificationsView',
      viewFile: 'features/notifications/views/notifications_view.dart',
      controller: 'NotificationsController',
      controllerFile:
          'features/notifications/controllers/notifications_controller.dart',
      order: 1,
    ),
  );

  /// End-to-end CRUD reference module.
  static const crud = Feature(
    id: 'crud',
    title: 'Sample CRUD Module',
    description: 'List, search, paginate, detail, create/edit, delete',
    group: 'Data',
    routes: [
      FeatureRoute(
        name: 'items',
        path: '/items',
        view: 'ItemListView',
        viewFile: 'features/items/views/item_list_view.dart',
        binding: 'ItemListBinding',
        bindingFile: 'features/items/bindings/item_list_binding.dart',
      ),
      FeatureRoute(
        name: 'itemDetail',
        path: '/items/detail',
        view: 'ItemDetailView',
        viewFile: 'features/items/views/item_detail_view.dart',
        binding: 'ItemDetailBinding',
        bindingFile: 'features/items/bindings/item_detail_binding.dart',
        transition: 'rightToLeft',
      ),
      FeatureRoute(
        name: 'itemForm',
        path: '/items/form',
        view: 'ItemFormView',
        viewFile: 'features/items/views/item_form_view.dart',
        binding: 'ItemFormBinding',
        bindingFile: 'features/items/bindings/item_form_binding.dart',
        transition: 'downToUp',
      ),
    ],
  );

  /// Every selectable feature, in wizard display order.
  static const List<Feature> features = [
    splash,
    onboarding,
    login,
    register,
    forgotPassword,
    home,
    mainShell,
    notifications,
    profile,
    settings,
    crud,
  ];

  /// Looks up a feature by [id], or returns `null` if unknown.
  static Feature? featureById(String id) {
    for (final feature in features) {
      if (feature.id == id) return feature;
    }
    return null;
  }

  // ── Add-ons ─────────────────────────────────────────────────────

  /// Persisted light/dark theme switching.
  static const themeSwitcher = AddOn(
    id: 'theme_switcher',
    title: 'Theme Switcher',
    description: 'Light/dark toggle persisted across restarts',
  );

  /// GetX-based translations with a language switcher.
  ///
  /// `flutter_localizations` pins `intl` from the Flutter SDK, so this add-on
  /// raises the base `intl` constraint to match — otherwise version solving
  /// fails the moment it is selected.
  static const localization = AddOn(
    id: 'localization',
    title: 'Localization',
    description: 'GetX translations with English + Arabic (RTL) samples',
    dependencies: {'intl': '^0.20.2'},
    sdkDependencies: {'flutter_localizations'},
  );

  /// Global offline detection banner.
  static const connectivity = AddOn(
    id: 'connectivity',
    title: 'Offline Banner',
    description: 'Global connectivity listener with no-internet banner',
  );

  /// Cached remote images and shimmer placeholders.
  static const imageCache = AddOn(
    id: 'image_cache',
    title: 'Cached Images + Shimmer',
    description: 'Network image widget with shimmer loading placeholders',
    dependencies: {
      'cached_network_image': '^3.4.1',
      'shimmer': '^3.0.0',
    },
  );

  /// Separate dev/staging/prod entry points.
  static const flavors = AddOn(
    id: 'flavors',
    title: 'Build Flavors',
    description: 'main_dev / main_staging / main_prod entry points + scripts',
  );

  /// Unit test scaffolding with mocks.
  static const tests = AddOn(
    id: 'tests',
    title: 'Test Scaffolding',
    description: 'Controller and validator tests with mocktail mocks',
    devDependencies: {'mocktail': '^1.0.4'},
  );

  /// Continuous integration workflow.
  static const ci = AddOn(
    id: 'ci',
    title: 'GitHub Actions CI',
    description: 'Workflow running format, analyze, test on every push',
  );

  /// Generated project documentation.
  static const docs = AddOn(
    id: 'docs',
    title: 'Project Documentation',
    description: 'README and ARCHITECTURE.md describing the generated layers',
  );

  /// Every selectable add-on, in wizard display order.
  static const List<AddOn> addOns = [
    themeSwitcher,
    localization,
    connectivity,
    imageCache,
    flavors,
    tests,
    ci,
    docs,
  ];

  /// Looks up an add-on by [id], or returns `null` if unknown.
  static AddOn? addOnById(String id) {
    for (final addOn in addOns) {
      if (addOn.id == id) return addOn;
    }
    return null;
  }

  // ── Presets ─────────────────────────────────────────────────────

  /// Splash and a single home screen — the smallest runnable app.
  static const minimal = Preset(
    id: 'minimal',
    title: 'Minimal',
    description: 'Splash + Home only',
    featureIds: {'splash', 'home'},
    addOnIds: {'docs'},
  );

  /// The common starting point for a new product.
  static const starter = Preset(
    id: 'starter',
    title: 'Starter',
    description: 'Splash, onboarding, auth, home, profile, settings',
    featureIds: {
      'splash',
      'onboarding',
      'login',
      'register',
      'forgot_password',
      'home',
      'profile',
      'settings',
    },
    addOnIds: {'theme_switcher', 'connectivity', 'docs'},
  );

  /// Everything, including the CRUD reference module and tooling.
  static const enterprise = Preset(
    id: 'enterprise',
    title: 'Enterprise',
    description: 'Everything: starter + tab shell + CRUD module + tooling',
    featureIds: {
      'splash',
      'onboarding',
      'login',
      'register',
      'forgot_password',
      'home',
      'main_shell',
      'notifications',
      'profile',
      'settings',
      'crud',
    },
    addOnIds: {
      'theme_switcher',
      'localization',
      'connectivity',
      'image_cache',
      'flavors',
      'tests',
      'ci',
      'docs',
    },
  );

  /// Hand-picked features and add-ons.
  static const custom = Preset(
    id: 'custom',
    title: 'Custom',
    description: 'Choose features and add-ons yourself',
    featureIds: {'splash', 'login', 'home'},
    addOnIds: {'docs'},
  );

  /// Every preset, in wizard display order.
  static const List<Preset> presets = [minimal, starter, enterprise, custom];

  /// Looks up a preset by [id], or returns `null` if unknown.
  static Preset? presetById(String id) {
    for (final preset in presets) {
      if (preset.id == id) return preset;
    }
    return null;
  }
}
