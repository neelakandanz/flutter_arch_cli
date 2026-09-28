import 'package:flutter_archx/src/generators/templates/pubspec_template.dart';
import 'package:flutter_archx/src/generators/templates/route_templates.dart';
import 'package:flutter_archx/src/models/project_config.dart';
import 'package:flutter_archx/src/models/storage_backend.dart';
import 'package:test/test.dart';

ProjectConfig buildConfig({
  Set<String> features = const {'home'},
  Set<String> addOns = const {},
  StorageBackend storage = StorageBackend.fallback,
}) {
  return ProjectConfig(
    storage: storage,
    projectName: 'demo_app',
    projectPath: '/tmp/demo_app',
    org: 'com.example',
    description: 'A demo app.',
    featureIds: features,
    addOnIds: addOns,
    initGit: true,
    runPubGet: true,
  );
}

void main() {
  group('RouteTemplates', () {
    test('emits a constant only for selected features', () {
      final routes = RouteTemplates.generate(
        config: buildConfig(features: {'splash', 'login', 'home'}),
      )['lib/app/routes/app_routes.dart']!;

      expect(routes, contains("static const String login = '/login';"));
      expect(routes, contains("static const String home = '/home';"));
      // Match the declaration, not the bare word — the file's doc comment
      // legitimately contains prose like "register".
      expect(routes, isNot(contains('static const String register')));
      expect(routes, isNot(contains('static const String items')));
    });

    test('emits a GetPage and imports only for selected features', () {
      final pages = RouteTemplates.generate(
        config: buildConfig(features: {'splash', 'home'}),
      )['lib/app/routes/app_pages.dart']!;

      expect(pages, contains('name: AppRoutes.splash,'));
      expect(pages, contains('page: () => const SplashView(),'));
      expect(pages, contains('binding: SplashBinding(),'));
      expect(
        pages,
        contains("import '../../features/splash/views/splash_view.dart';"),
      );
      expect(pages, isNot(contains('LoginView')));
    });

    test('exposes the resolved initial route', () {
      final pages = RouteTemplates.generate(
        config: buildConfig(features: {'splash', 'login', 'home'}),
      )['lib/app/routes/app_pages.dart']!;

      expect(
        pages,
        contains('static const String initial = AppRoutes.splash;'),
      );
    });

    test('generates a page for every route of a multi-route feature', () {
      final pages = RouteTemplates.generate(
        config: buildConfig(features: {'crud'}),
      )['lib/app/routes/app_pages.dart']!;

      for (final view in ['ItemListView', 'ItemDetailView', 'ItemFormView']) {
        expect(pages, contains('page: () => const $view(),'));
      }
    });

    test('imports are emitted once even when a feature shares a folder', () {
      final pages = RouteTemplates.generate(
        config: buildConfig(features: {'login', 'register', 'forgot_password'}),
      )['lib/app/routes/app_pages.dart']!;

      final loginImports = 'import '
          "'../../features/authentication/views/login_view.dart';";
      expect(
        RegExp(RegExp.escape(loginImports)).allMatches(pages),
        hasLength(1),
      );
    });
  });

  group('PubspecTemplate', () {
    test('always includes the packages the core layer imports', () {
      final pubspec = PubspecTemplate.generate(config: buildConfig());

      for (final package in [
        'get:',
        'dio:',
        'flutter_secure_storage:',
        'connectivity_plus:',
        'logger:',
        'intl:',
      ]) {
        expect(pubspec, contains(package));
      }
    });

    test('defaults local storage to hive_ce and never adds get_storage', () {
      final pubspec = PubspecTemplate.generate(config: buildConfig());

      expect(pubspec, contains('hive_ce:'));
      expect(pubspec, contains('hive_ce_flutter:'));
      expect(pubspec, isNot(contains('get_storage')));
      expect(pubspec, isNot(contains('drift')));
      expect(pubspec, isNot(contains('sqflite')));
    });

    test('adds only the chosen storage backend packages', () {
      final drift = PubspecTemplate.generate(
        config: buildConfig(storage: StorageBackend.drift),
      );
      expect(drift, contains('drift:'));
      expect(drift, contains('drift_flutter:'));
      expect(drift, isNot(contains('hive_ce')));

      final sqflite = PubspecTemplate.generate(
        config: buildConfig(storage: StorageBackend.sqflite),
      );
      expect(sqflite, contains('sqflite:'));
      expect(sqflite, contains('path:'));
      expect(sqflite, isNot(contains('hive_ce')));
    });

    test('omits add-on packages that were not selected', () {
      final pubspec = PubspecTemplate.generate(config: buildConfig());

      expect(pubspec, isNot(contains('cached_network_image')));
      expect(pubspec, isNot(contains('shimmer')));
      expect(pubspec, isNot(contains('mocktail')));
      expect(pubspec, isNot(contains('flutter_localizations')));
    });

    test('adds add-on packages that were selected', () {
      final pubspec = PubspecTemplate.generate(
        config: buildConfig(addOns: {'image_cache', 'tests'}),
      );

      expect(pubspec, contains('cached_network_image:'));
      expect(pubspec, contains('shimmer:'));
      expect(pubspec, contains('mocktail:'));
    });

    test('localization raises the intl constraint it pins', () {
      final pubspec = PubspecTemplate.generate(
        config: buildConfig(addOns: {'localization'}),
      );

      expect(pubspec, contains('flutter_localizations:'));
      expect(pubspec, contains('intl: ^0.20.2'));
      expect(pubspec, isNot(contains('intl: ^0.19.0')));
    });
  });
}
