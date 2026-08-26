import 'package:flutter_archx/src/models/project_config.dart';
import 'package:test/test.dart';

ProjectConfig buildConfig({
  Set<String> features = const {'home'},
  Set<String> addOns = const {},
}) {
  return ProjectConfig(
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
  group('dependency resolution', () {
    test('pulls in login when register is selected alone', () {
      final config = buildConfig(features: {'register'});
      expect(config.featureIds, containsAll(<String>['register', 'login']));
    });

    test('pulls in home when the tab shell is selected alone', () {
      final config = buildConfig(features: {'main_shell'});
      expect(config.featureIds, containsAll(<String>['main_shell', 'home']));
    });

    test('leaves an already-complete selection untouched', () {
      final config = buildConfig(features: {'splash', 'home'});
      expect(config.featureIds, equals(<String>{'splash', 'home'}));
    });

    test('ignores unknown ids without throwing', () {
      final config = buildConfig(features: {'home', 'not_a_feature'});
      expect(config.featureIds, contains('home'));
    });
  });

  group('route resolution', () {
    test('opens on splash when it is selected', () {
      final config = buildConfig(features: {'splash', 'login', 'home'});
      expect(config.initialRoute, equals('splash'));
    });

    test('falls back to onboarding, then login, then the shell', () {
      expect(
        buildConfig(features: {'onboarding', 'login', 'home'}).initialRoute,
        equals('onboarding'),
      );
      expect(
        buildConfig(features: {'login', 'home'}).initialRoute,
        equals('login'),
      );
      expect(
        buildConfig(features: {'main_shell'}).initialRoute,
        equals('main'),
      );
    });

    test('opens on the only route when nothing else applies', () {
      expect(buildConfig(features: {'home'}).initialRoute, equals('home'));
      expect(
          buildConfig(features: {'settings'}).initialRoute, equals('settings'));
    });

    test('the tab shell wins over home as the post-login destination', () {
      final config = buildConfig(features: {'login', 'home', 'main_shell'});
      expect(config.homeRoute, equals('main'));
    });

    test('authRoute falls back to home when there is no login', () {
      final config = buildConfig(features: {'splash', 'home'});
      expect(config.hasAuth, isFalse);
      expect(config.authRoute, equals('home'));
    });

    test('collects routes from every selected feature', () {
      final config = buildConfig(features: {'splash', 'crud'});
      expect(
        config.routes.map((route) => route.name),
        containsAll(<String>['splash', 'items', 'itemDetail', 'itemForm']),
      );
    });
  });

  group('tab features', () {
    test('are empty unless the shell is selected', () {
      final config = buildConfig(features: {'home', 'profile', 'settings'});
      expect(config.tabFeatures, isEmpty);
    });

    test('are ordered by tab order when the shell is selected', () {
      final config = buildConfig(
        features: {
          'main_shell',
          'home',
          'profile',
          'settings',
          'notifications'
        },
      );
      expect(
        config.tabFeatures.map((feature) => feature.id),
        equals(<String>['home', 'notifications', 'profile', 'settings']),
      );
    });

    test('exclude features that were not selected', () {
      final config = buildConfig(features: {'main_shell', 'home', 'settings'});
      expect(
        config.tabFeatures.map((feature) => feature.id),
        equals(<String>['home', 'settings']),
      );
    });
  });

  group('add-ons', () {
    test('hasAddOn reflects the selection', () {
      final config = buildConfig(addOns: {'theme_switcher'});
      expect(config.hasAddOn('theme_switcher'), isTrue);
      expect(config.hasAddOn('localization'), isFalse);
    });
  });
}
