import '../../utils/string_utils.dart';

/// Generates the main.dart and app/ layer templates.
class MainTemplate {
  const MainTemplate._();

  /// Returns all files for the app layer as a map of {relativePath: content}.
  static Map<String, String> generate({required String projectName}) {
    final appClass = StringUtils.toPascalCase(projectName);

    return {
      'lib/main.dart': _mainDart(projectName, appClass),
      'lib/app/app.dart': _appDart(projectName, appClass),
      'lib/app/routes/app_routes.dart': _appRoutes(),
      'lib/app/routes/app_pages.dart': _appPages(projectName),
      'lib/app/bindings/initial_binding.dart': _initialBinding(projectName),
      'lib/app/config/app_config.dart': _appConfig(),
      'lib/app/config/environment.dart': _environment(),
      'lib/app/config/flavor.dart': _flavor(),
      'lib/app/theme/app_theme.dart': _appTheme(),
      'lib/app/theme/app_colors.dart': _appColors(),
      'lib/app/theme/app_text_styles.dart': _appTextStyles(),
      'lib/app/theme/app_dimensions.dart': _appDimensions(),
    };
  }

  static String _mainDart(String projectName, String appClass) => '''
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'app/app.dart';
import 'app/config/environment.dart';
import 'core/services/logging_service.dart';

/// Application entry point.
///
/// Initializes all required services before launching the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize local storage
  await GetStorage.init();

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUIOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  // Initialize environment
  Environment.init(flavor: Flavor.dev);

  // Initialize logging
  LoggingService.init();

  runApp(const ${appClass}App());
}
''';

  static String _appDart(String projectName, String appClass) => '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'bindings/initial_binding.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';
import 'theme/app_theme.dart';

/// Root application widget.
///
/// Configures GetMaterialApp with routing, theming, and initial bindings.
class ${appClass}App extends StatelessWidget {
  const ${appClass}App({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: '${StringUtils.toTitleCase(projectName)}',
      debugShowCheckedModeBanner: false,

      // Theme
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,

      // Routing
      initialRoute: AppRoutes.splash,
      getPages: AppPages.pages,

      // Dependency Injection
      initialBinding: InitialBinding(),

      // Localization
      locale: Get.deviceLocale,
      fallbackLocale: const Locale('en', 'US'),

      // Transition
      defaultTransition: Transition.cupertino,
      transitionDuration: const Duration(milliseconds: 300),
    );
  }
}
''';

  static String _appRoutes() => '''
/// Centralized route path constants.
///
/// All route paths used in the application are defined here
/// to avoid hardcoded strings and ensure consistency.
abstract class AppRoutes {
  AppRoutes._();

  // --- Core Routes ---
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';

  // --- Authentication ---
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';

  // --- Main ---
  static const String dashboard = '/dashboard';

  // --- Features ---
  static const String employees = '/employees';
  static const String employeeDetail = '/employees/detail';
  static const String attendance = '/attendance';
  static const String payroll = '/payroll';
  static const String leave = '/leave';
  static const String leaveRequest = '/leave/request';
  static const String recruitment = '/recruitment';
  static const String reports = '/reports';

  // --- Settings ---
  static const String settings = '/settings';
  static const String profile = '/profile';
}
''';

  static String _appPages(String projectName) => '''
import 'package:get/get.dart';

import '../../features/authentication/bindings/auth_binding.dart';
import '../../features/authentication/views/login_view.dart';
import '../../features/dashboard/bindings/dashboard_binding.dart';
import '../../features/dashboard/views/dashboard_view.dart';
import 'app_routes.dart';

/// Application page/route definitions.
///
/// Maps each route path to its corresponding view and binding.
/// Add new pages here as features are developed.
class AppPages {
  AppPages._();

  static final List<GetPage<dynamic>> pages = [
    // --- Authentication ---
    GetPage<dynamic>(
      name: AppRoutes.login,
      page: () => const LoginView(),
      binding: AuthBinding(),
      transition: Transition.fadeIn,
    ),

    // --- Dashboard ---
    GetPage<dynamic>(
      name: AppRoutes.dashboard,
      page: () => const DashboardView(),
      binding: DashboardBinding(),
      transition: Transition.fadeIn,
    ),

    // TODO: Add more pages as features are developed.
    // Example:
    // GetPage(
    //   name: AppRoutes.employees,
    //   page: () => const EmployeesView(),
    //   binding: EmployeesBinding(),
    // ),
  ];
}
''';

  static String _initialBinding(String projectName) => '''
import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/logging_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/storage/secure_storage.dart';

/// Global bindings that are initialized when the app starts.
///
/// Register services and repositories that should be available
/// throughout the entire application lifecycle.
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    // --- Storage ---
    Get.put<LocalStorage>(LocalStorage(), permanent: true);
    Get.put<SecureStorage>(SecureStorage(), permanent: true);

    // --- Services ---
    Get.put<LoggingService>(LoggingService(), permanent: true);
    Get.put<AuthService>(AuthService(), permanent: true);

    // --- Network ---
    Get.put<ApiClient>(ApiClient(), permanent: true);
  }
}
''';

  static String _appConfig() => '''
import 'environment.dart';

/// Application configuration singleton.
///
/// Provides access to runtime configuration values that vary
/// by environment (dev, staging, production).
class AppConfig {
  AppConfig._();

  static final AppConfig _instance = AppConfig._();
  static AppConfig get instance => _instance;

  late String baseUrl;
  late String apiKey;
  late bool enableLogging;
  late int connectTimeout;
  late int receiveTimeout;

  /// Initializes the configuration based on the current environment.
  void init() {
    switch (Environment.current) {
      case Flavor.dev:
        baseUrl = 'https://dev-api.example.com/api/v1';
        apiKey = 'dev-api-key';
        enableLogging = true;
        connectTimeout = 30000;
        receiveTimeout = 30000;
      case Flavor.staging:
        baseUrl = 'https://staging-api.example.com/api/v1';
        apiKey = 'staging-api-key';
        enableLogging = true;
        connectTimeout = 15000;
        receiveTimeout = 15000;
      case Flavor.prod:
        baseUrl = 'https://api.example.com/api/v1';
        apiKey = 'prod-api-key';
        enableLogging = false;
        connectTimeout = 10000;
        receiveTimeout = 10000;
    }
  }
}
''';

  static String _environment() => '''
import 'flavor.dart';

export 'flavor.dart';

/// Manages the current application environment.
///
/// Call [Environment.init] in `main()` to set the active flavor
/// before the app launches.
class Environment {
  Environment._();

  static Flavor _currentFlavor = Flavor.dev;

  /// The currently active flavor.
  static Flavor get current => _currentFlavor;

  /// Whether the app is running in development mode.
  static bool get isDev => _currentFlavor == Flavor.dev;

  /// Whether the app is running in staging mode.
  static bool get isStaging => _currentFlavor == Flavor.staging;

  /// Whether the app is running in production mode.
  static bool get isProd => _currentFlavor == Flavor.prod;

  /// Initializes the environment with the given [flavor].
  static void init({required Flavor flavor}) {
    _currentFlavor = flavor;
  }
}
''';

  static String _flavor() => '''
/// Application flavor/environment variants.
///
/// Used to configure different API endpoints, logging levels,
/// and feature flags per environment.
enum Flavor {
  /// Development environment.
  dev,

  /// Staging/QA environment.
  staging,

  /// Production environment.
  prod;

  /// Returns a human-readable label for the flavor.
  String get label {
    switch (this) {
      case Flavor.dev:
        return 'Development';
      case Flavor.staging:
        return 'Staging';
      case Flavor.prod:
        return 'Production';
    }
  }
}
''';

  static String _appTheme() => '''
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

/// Application theme configuration.
///
/// Provides both light and dark [ThemeData] with consistent
/// styling across the application.
class AppTheme {
  AppTheme._();

  /// Light theme configuration.
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primarySwatch: AppColors.primarySwatch,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.backgroundLight,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: AppColors.surfaceLight,
        error: AppColors.error,
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimaryLight,
        titleTextStyle: AppTextStyles.heading6.copyWith(
          color: AppColors.textPrimaryLight,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: AppTextStyles.button,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceLight,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error),
        ),
      ),
      cardTheme: CardTheme(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  /// Dark theme configuration.
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primarySwatch: AppColors.primarySwatch,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.backgroundDark,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: AppColors.surfaceDark,
        error: AppColors.error,
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: AppColors.backgroundDark,
        foregroundColor: AppColors.textPrimaryDark,
        titleTextStyle: AppTextStyles.heading6.copyWith(
          color: AppColors.textPrimaryDark,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: AppTextStyles.button,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceDark,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error),
        ),
      ),
      cardTheme: CardTheme(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}
''';

  static String _appColors() => '''
import 'package:flutter/material.dart';

/// Application color constants.
///
/// Centralized color definitions for consistent theming.
/// Modify these values to match your brand guidelines.
class AppColors {
  AppColors._();

  // --- Primary Palette ---
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryLight = Color(0xFF60A5FA);
  static const Color primaryDark = Color(0xFF1D4ED8);

  static const MaterialColor primarySwatch = MaterialColor(
    0xFF2563EB,
    <int, Color>{
      50: Color(0xFFEFF6FF),
      100: Color(0xFFDBEAFE),
      200: Color(0xFFBFDBFE),
      300: Color(0xFF93C5FD),
      400: Color(0xFF60A5FA),
      500: Color(0xFF3B82F6),
      600: Color(0xFF2563EB),
      700: Color(0xFF1D4ED8),
      800: Color(0xFF1E40AF),
      900: Color(0xFF1E3A8A),
    },
  );

  // --- Secondary Palette ---
  static const Color secondary = Color(0xFF7C3AED);
  static const Color secondaryLight = Color(0xFFA78BFA);
  static const Color secondaryDark = Color(0xFF5B21B6);

  // --- Semantic Colors ---
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // --- Background ---
  static const Color backgroundLight = Color(0xFFF8FAFC);
  static const Color backgroundDark = Color(0xFF0F172A);

  // --- Surface ---
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF1E293B);

  // --- Text ---
  static const Color textPrimaryLight = Color(0xFF0F172A);
  static const Color textSecondaryLight = Color(0xFF64748B);
  static const Color textPrimaryDark = Color(0xFFF1F5F9);
  static const Color textSecondaryDark = Color(0xFF94A3B8);

  // --- Border ---
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color borderDark = Color(0xFF334155);

  // --- Shimmer ---
  static const Color shimmerBase = Color(0xFFE2E8F0);
  static const Color shimmerHighlight = Color(0xFFF1F5F9);
}
''';

  static String _appTextStyles() => '''
import 'package:flutter/material.dart';

/// Application typography system.
///
/// Defines consistent text styles used across the application.
/// Based on Material Design 3 type scale.
class AppTextStyles {
  AppTextStyles._();

  static const String _fontFamily = 'Roboto';

  // --- Display ---
  static const TextStyle display1 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 57,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.25,
    height: 1.12,
  );

  static const TextStyle display2 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 45,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.16,
  );

  static const TextStyle display3 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 36,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.22,
  );

  // --- Headings ---
  static const TextStyle heading1 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.25,
  );

  static const TextStyle heading2 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.29,
  );

  static const TextStyle heading3 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.33,
  );

  static const TextStyle heading4 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.27,
  );

  static const TextStyle heading5 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.33,
  );

  static const TextStyle heading6 = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.15,
    height: 1.5,
  );

  // --- Body ---
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.5,
    height: 1.5,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.25,
    height: 1.43,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.4,
    height: 1.33,
  );

  // --- Labels ---
  static const TextStyle labelLarge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
    height: 1.43,
  );

  static const TextStyle labelMedium = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.5,
    height: 1.33,
  );

  static const TextStyle labelSmall = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.5,
    height: 1.45,
  );

  // --- Button ---
  static const TextStyle button = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
    height: 1.43,
  );

  // --- Caption ---
  static const TextStyle caption = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.4,
    height: 1.33,
  );

  // --- Overline ---
  static const TextStyle overline = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 10,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.5,
    height: 1.6,
  );
}
''';

  static String _appDimensions() => '''
/// Application dimension constants.
///
/// Centralized spacing, sizing, and radius values
/// for consistent layouts across the application.
class AppDimensions {
  AppDimensions._();

  // --- Spacing ---
  static const double spacingXxs = 2.0;
  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 12.0;
  static const double spacingLg = 16.0;
  static const double spacingXl = 24.0;
  static const double spacingXxl = 32.0;
  static const double spacing3xl = 48.0;
  static const double spacing4xl = 64.0;

  // --- Border Radius ---
  static const double radiusSm = 4.0;
  static const double radiusMd = 8.0;
  static const double radiusLg = 12.0;
  static const double radiusXl = 16.0;
  static const double radiusXxl = 24.0;
  static const double radiusFull = 999.0;

  // --- Icon Sizes ---
  static const double iconSm = 16.0;
  static const double iconMd = 24.0;
  static const double iconLg = 32.0;
  static const double iconXl = 48.0;

  // --- Button Heights ---
  static const double buttonHeightSm = 36.0;
  static const double buttonHeightMd = 44.0;
  static const double buttonHeightLg = 52.0;

  // --- App Bar ---
  static const double appBarHeight = 56.0;

  // --- Bottom Nav ---
  static const double bottomNavHeight = 64.0;

  // --- Card ---
  static const double cardElevation = 2.0;
  static const double cardRadius = 16.0;
  static const double cardPadding = 16.0;

  // --- Input ---
  static const double inputHeight = 48.0;
  static const double inputRadius = 12.0;

  // --- Avatar ---
  static const double avatarSm = 32.0;
  static const double avatarMd = 48.0;
  static const double avatarLg = 64.0;
  static const double avatarXl = 96.0;

  // --- Maximum Widths ---
  static const double maxWidthMobile = 480.0;
  static const double maxWidthTablet = 768.0;
  static const double maxWidthDesktop = 1200.0;
}
''';
}
