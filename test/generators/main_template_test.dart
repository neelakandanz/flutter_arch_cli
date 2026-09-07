import 'package:flutter_archx/src/generators/templates/main_template.dart';
import 'package:flutter_archx/src/models/project_config.dart';
import 'package:flutter_archx/src/models/theme_palette.dart';
import 'package:test/test.dart';

String appColors({ThemePalette? palette}) {
  final config = ProjectConfig(
    projectName: 'demo_app',
    projectPath: '/tmp/demo_app',
    org: 'com.example',
    description: 'A demo app.',
    featureIds: const {'splash', 'home'},
    addOnIds: const {},
    initGit: false,
    runPubGet: false,
    palette: palette ?? ThemePalette.mono,
  );
  return MainTemplate.generate(
      config: config)['lib/app/theme/app_colors.dart']!;
}

String appTheme() {
  final config = ProjectConfig(
    projectName: 'demo_app',
    projectPath: '/tmp/demo_app',
    org: 'com.example',
    description: 'A demo app.',
    featureIds: const {'home'},
    addOnIds: const {},
    initGit: false,
    runPubGet: false,
  );
  return MainTemplate.generate(config: config)['lib/app/theme/app_theme.dart']!;
}

void main() {
  group('app_colors.dart', () {
    test('defaults to black on a white background', () {
      final colors = appColors();
      expect(
          colors, contains('static const Color primary = Color(0xFF111111)'));
      expect(
        colors,
        contains('static const Color backgroundLight = Color(0xFFFFFFFF)'),
      );
      expect(
        colors,
        contains('static const Color onPrimary = Color(0xFFFFFFFF)'),
      );
    });

    test('writes the selected palette', () {
      final colors = appColors(palette: ThemePalette.parse('teal')!);
      expect(
          colors, contains('static const Color primary = Color(0xFF0D9488)'));
      // Colored palettes keep the slate neutrals.
      expect(
        colors,
        contains('static const Color backgroundLight = Color(0xFFF8FAFC)'),
      );
    });

    test('writes a custom hex seed', () {
      final colors = appColors(palette: ThemePalette.parse('#0f766e')!);
      expect(colors, contains('Color(0xFF0F766E)'));
      expect(colors, contains('Generated from the "#0f766e" palette'));
    });

    test('emits a swatch entry per stop, primary first', () {
      final colors = appColors(palette: ThemePalette.blue);
      expect(colors, contains('MaterialColor(\n    0xFF2563EB,'));
      for (final stop in [50, 100, 200, 300, 400, 500, 600, 700, 800, 900]) {
        expect(colors, contains('      $stop: Color(0x'));
      }
    });

    test('keeps semantic colors out of the palette', () {
      for (final palette in [ThemePalette.mono, ThemePalette.blue]) {
        expect(
          appColors(palette: palette),
          contains('static const Color error = Color(0xFFEF4444)'),
        );
      }
    });
  });

  group('app_theme.dart', () {
    test('light theme takes its foreground from onPrimary', () {
      final theme = appTheme();
      expect(theme, contains('onPrimary: AppColors.onPrimary'));
      expect(theme, contains('foregroundColor: AppColors.onPrimary'));
    });

    test('dark theme uses the dark-mode brand color', () {
      final theme = appTheme();
      expect(theme, contains('primary: AppColors.primaryDarkMode'));
      expect(theme, contains('onPrimary: AppColors.onPrimaryDarkMode'));
      expect(theme, contains('foregroundColor: AppColors.onPrimaryDarkMode'));
    });

    test('no longer hardcodes white button labels', () {
      expect(appTheme(), isNot(contains('foregroundColor: Colors.white')));
    });
  });
}
