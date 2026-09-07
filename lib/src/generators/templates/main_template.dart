import '../../models/project_config.dart';
import '../../models/theme_palette.dart';
import '../../utils/string_utils.dart';

/// Generates the entry point and the `app/` layer.
///
/// The routing files are produced separately by `RouteTemplates`, because
/// they are derived from the selected features rather than fixed.
class MainTemplate {
  const MainTemplate._();

  /// Returns all files for the app layer as a map of {relativePath: content}.
  static Map<String, String> generate({required ProjectConfig config}) {
    final appClass = StringUtils.toPascalCase(config.projectName);

    return {
      'lib/main.dart': _mainDart(config),
      'lib/bootstrap.dart': _bootstrap(config, appClass),
      'lib/app/app.dart': _appDart(config, appClass),
      'lib/app/bindings/initial_binding.dart': _initialBinding(config),
      'lib/app/config/app_config.dart': _appConfig(),
      'lib/app/config/environment.dart': _environment(),
      'lib/app/config/flavor.dart': _flavor(),
      'lib/app/theme/app_theme.dart': _appTheme(),
      'lib/app/theme/app_colors.dart': _appColors(config),
      'lib/app/theme/app_text_styles.dart': _appTextStyles(),
      'lib/app/theme/app_dimensions.dart': _appDimensions(),
    };
  }

  static String _mainDart(ProjectConfig config) {
    final flavorNote = config.hasAddOn('flavors')
        ? '''
///
/// This is the default entry point. The flavor-specific entry points live in
/// `main_dev.dart`, `main_staging.dart`, and `main_prod.dart`.'''
        : '';

    return '''
import 'app/config/flavor.dart';
import 'bootstrap.dart';

/// Application entry point.$flavorNote
Future<void> main() => bootstrap(Flavor.dev);
''';
  }

  static String _bootstrap(ProjectConfig config, String appClass) {
    final preRunServices = <String>[
      if (config.hasAddOn('theme_switcher'))
        '  Get.put<ThemeService>(ThemeService(), permanent: true)\n'
            '      .loadPersistedMode();',
      if (config.hasAddOn('localization'))
        '  Get.put<LocalizationService>(LocalizationService(), permanent: true)\n'
            '      .loadPersistedLanguage();',
    ];

    final needsEarlyStorage = preRunServices.isNotEmpty;

    final imports = <String>[
      "import 'package:flutter/material.dart';",
      "import 'package:flutter/services.dart';",
      // Only the early-service registrations below touch Get.
      if (needsEarlyStorage) "import 'package:get/get.dart';",
      "import 'package:get_storage/get_storage.dart';",
      '',
      "import 'app/app.dart';",
      "import 'app/config/app_config.dart';",
      "import 'app/config/environment.dart';",
      if (config.hasAddOn('localization'))
        "import 'core/localization/localization_service.dart';",
      "import 'core/services/logging_service.dart';",
      if (config.hasAddOn('theme_switcher'))
        "import 'core/services/theme_service.dart';",
      if (needsEarlyStorage) "import 'core/storage/local_storage.dart';",
    ];

    // The storage wrapper is needed before runApp so persisted preferences
    // are available for the very first frame.
    final earlyStorage = needsEarlyStorage
        ? '''

  // Preferences read below need the storage wrapper to already exist.
  Get.put<LocalStorage>(LocalStorage(), permanent: true);
${preRunServices.join('\n')}
'''
        : '';

    return '''
${imports.join('\n')}

/// Boots the application for the given [flavor].
///
/// Every entry point funnels through here so initialization order is
/// defined in exactly one place.
Future<void> bootstrap(Flavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();

  // Local storage must be ready before anything reads a preference.
  await GetStorage.init();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  Environment.init(flavor: flavor);
  AppConfig.instance.init();
  LoggingService.init();
$earlyStorage
  runApp(const ${appClass}App());
}
''';
  }

  static String _appDart(ProjectConfig config, String appClass) {
    final hasTheme = config.hasAddOn('theme_switcher');
    final hasLocale = config.hasAddOn('localization');
    final hasOffline = config.hasAddOn('connectivity');

    final imports = <String>[
      "import 'package:flutter/material.dart';",
      if (hasLocale)
        "import 'package:flutter_localizations/flutter_localizations.dart';",
      "import 'package:get/get.dart';",
      '',
      if (hasLocale) ...[
        "import '../core/localization/app_translations.dart';",
        "import '../core/localization/localization_service.dart';",
      ],
      if (hasTheme) "import '../core/services/theme_service.dart';",
      if (hasOffline) "import '../shared/widgets/offline_banner.dart';",
      "import 'bindings/initial_binding.dart';",
      "import 'routes/app_pages.dart';",
      "import 'theme/app_theme.dart';",
    ];

    final themeMode = hasTheme
        ? 'themeMode: Get.find<ThemeService>().mode,'
        : 'themeMode: ThemeMode.system,';

    final localization = hasLocale
        ? '''

      // Localization
      translations: AppTranslations(),
      locale: Get.find<LocalizationService>().locale,
      fallbackLocale: LocalizationService.fallbackLocale,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: LocalizationService.supported
          .map((item) => item.locale)
          .toList(),'''
        : '''

      // Localization
      locale: Get.deviceLocale,
      fallbackLocale: const Locale('en', 'US'),''';

    final builder = hasOffline
        ? '''

      // Wraps every route, so the offline banner is global.
      builder: (context, child) =>
          OfflineBanner(child: child ?? const SizedBox.shrink()),'''
        : '';

    return '''
${imports.join('\n')}

/// Root application widget.
///
/// Configures GetMaterialApp with routing, theming, and initial bindings.
class ${appClass}App extends StatelessWidget {
  const ${appClass}App({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: '${StringUtils.toTitleCase(config.projectName)}',
      debugShowCheckedModeBanner: false,

      // Theme
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      $themeMode

      // Routing
      initialRoute: AppPages.initial,
      getPages: AppPages.pages,

      // Dependency Injection
      initialBinding: InitialBinding(),$localization$builder

      // Transition
      defaultTransition: Transition.cupertino,
      transitionDuration: const Duration(milliseconds: 300),
    );
  }
}
''';
  }

  static String _initialBinding(ProjectConfig config) {
    final hasTheme = config.hasAddOn('theme_switcher');
    final hasLocale = config.hasAddOn('localization');
    final hasOffline = config.hasAddOn('connectivity');

    // Theme and localization services are registered in bootstrap(), before
    // the first frame, so they are deliberately absent here.
    final imports = <String>[
      "import 'package:get/get.dart';",
      '',
      "import '../../core/network/api_client.dart';",
      if (config.hasAuth) "import '../../core/services/auth_service.dart';",
      if (hasOffline) "import '../../core/services/connectivity_service.dart';",
      "import '../../core/services/logging_service.dart';",
      if (!hasTheme && !hasLocale)
        "import '../../core/storage/local_storage.dart';",
      "import '../../core/storage/secure_storage.dart';",
    ];

    final localStorage = (hasTheme || hasLocale)
        ? '    // LocalStorage is registered in bootstrap() — preferences are\n'
            '    // read before the first frame.\n'
        : '    Get.put<LocalStorage>(LocalStorage(), permanent: true);\n';

    return '''
${imports.join('\n')}

/// Global bindings initialized when the app starts.
///
/// Anything registered here is `permanent` and survives every route change.
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    // --- Storage ---
$localStorage    Get.put<SecureStorage>(SecureStorage(), permanent: true);

    // --- Services ---
    Get.put<LoggingService>(LoggingService(), permanent: true);
${config.hasAuth ? '    Get.put<AuthService>(AuthService(), permanent: true);\n' : ''}${hasOffline ? '    Get.put<ConnectivityService>(ConnectivityService(), permanent: true);\n' : ''}
    // --- Network ---
    Get.put<ApiClient>(ApiClient(), permanent: true);
  }
}
''';
  }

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
        onPrimary: AppColors.onPrimary,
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
          foregroundColor: AppColors.onPrimary,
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
      cardTheme: CardThemeData(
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
      primaryColor: AppColors.primaryDarkMode,
      scaffoldBackgroundColor: AppColors.backgroundDark,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primaryDarkMode,
        onPrimary: AppColors.onPrimaryDarkMode,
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
          backgroundColor: AppColors.primaryDarkMode,
          foregroundColor: AppColors.onPrimaryDarkMode,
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
          borderSide: const BorderSide(
            color: AppColors.primaryDarkMode,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}
''';

  static String _appColors(ProjectConfig config) {
    final palette = config.palette;
    final neutrals = palette.neutrals;

    String color(int argb) => 'Color(${ThemePalette.literalOf(argb)})';
    final swatch = palette.swatch.entries
        .map((entry) => '      ${entry.key}: ${color(entry.value)},')
        .join('\n');

    return '''
import 'package:flutter/material.dart';

/// Application color constants.
///
/// Centralized color definitions for consistent theming.
/// Generated from the "${palette.id}" palette (${palette.hex}).
/// Modify these values to match your brand guidelines.
class AppColors {
  AppColors._();

  // --- Primary Palette ---
  static const Color primary = ${color(palette.primary)};
  static const Color primaryLight = ${color(palette.primaryLight)};
  static const Color primaryDark = ${color(palette.primaryDark)};

  /// Foreground for content sitting on top of [primary].
  static const Color onPrimary = ${color(palette.onPrimary)};

  /// Brand color for the dark theme, and its foreground.
  ///
  /// A dark brand color would vanish against a dark scaffold, so the dark
  /// theme uses these instead of [primary]/[onPrimary].
  static const Color primaryDarkMode = ${color(palette.primaryDarkMode)};
  static const Color onPrimaryDarkMode = ${color(palette.onPrimaryDarkMode)};

  static const MaterialColor primarySwatch = MaterialColor(
    ${ThemePalette.literalOf(palette.primary)},
    <int, Color>{
$swatch
    },
  );

  // --- Secondary Palette ---
  static const Color secondary = ${color(palette.secondary)};
  static const Color secondaryLight = ${color(palette.secondaryLight)};
  static const Color secondaryDark = ${color(palette.secondaryDark)};

  // --- Semantic Colors ---
  // Deliberately kept colorful in every palette: a red error and a green
  // success are read faster than any brand-tinted equivalent.
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // --- Background ---
  static const Color backgroundLight = ${color(neutrals.backgroundLight)};
  static const Color backgroundDark = ${color(neutrals.backgroundDark)};

  // --- Surface ---
  static const Color surfaceLight = ${color(neutrals.surfaceLight)};
  static const Color surfaceDark = ${color(neutrals.surfaceDark)};

  // --- Text ---
  static const Color textPrimaryLight = ${color(neutrals.textPrimaryLight)};
  static const Color textSecondaryLight = ${color(neutrals.textSecondaryLight)};
  static const Color textPrimaryDark = ${color(neutrals.textPrimaryDark)};
  static const Color textSecondaryDark = ${color(neutrals.textSecondaryDark)};

  // --- Border ---
  static const Color borderLight = ${color(neutrals.borderLight)};
  static const Color borderDark = ${color(neutrals.borderDark)};

  // --- Shimmer ---
  static const Color shimmerBase = ${color(neutrals.shimmerBase)};
  static const Color shimmerHighlight = ${color(neutrals.shimmerHighlight)};
}
''';
  }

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
