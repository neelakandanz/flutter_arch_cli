import 'package:flutter_archx/src/models/project_config.dart';
import 'package:flutter_archx/src/models/theme_palette.dart';
import 'package:test/test.dart';

void main() {
  group('named palettes', () {
    test('mono is the default a project is generated with', () {
      final config = ProjectConfig(
        projectName: 'demo_app',
        projectPath: '/tmp/demo_app',
        org: 'com.example',
        description: 'A demo app.',
        featureIds: const {'home'},
        addOnIds: const {},
        initGit: true,
        runPubGet: true,
      );
      expect(config.palette.id, equals('mono'));
    });

    test('mono paints a pure white light background', () {
      expect(ThemePalette.mono.neutrals.backgroundLight, equals(0xFFFFFFFF));
      expect(ThemePalette.mono.neutrals.surfaceLight, equals(0xFFFFFFFF));
      expect(ThemePalette.mono.primary, equals(0xFF111111));
      expect(ThemePalette.mono.onPrimary, equals(0xFFFFFFFF));
    });

    test('mono inverts for the dark theme', () {
      expect(ThemePalette.mono.primaryDarkMode, equals(0xFFFFFFFF));
      expect(ThemePalette.mono.onPrimaryDarkMode, equals(0xFF111111));
    });

    test('blue keeps the pre-2.1 values', () {
      expect(ThemePalette.blue.primary, equals(0xFF2563EB));
      expect(ThemePalette.blue.secondary, equals(0xFF7C3AED));
      expect(ThemePalette.blue.neutrals.backgroundLight, equals(0xFFF8FAFC));
    });

    test('every named palette has a full 50-900 swatch', () {
      for (final palette in ThemePalette.all) {
        expect(
          palette.swatch.keys,
          containsAll(<int>[50, 100, 200, 300, 400, 500, 600, 700, 800, 900]),
          reason: '${palette.id} is missing swatch stops',
        );
      }
    });

    test('ids are unique', () {
      final ids = ThemePalette.all.map((palette) => palette.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
    });
  });

  group('parse', () {
    test('resolves palette names and aliases', () {
      expect(ThemePalette.parse('blue'), same(ThemePalette.blue));
      expect(ThemePalette.parse('  MONO '), same(ThemePalette.mono));
      expect(ThemePalette.parse('black'), same(ThemePalette.mono));
      expect(ThemePalette.parse('bw'), same(ThemePalette.mono));
      expect(ThemePalette.parse('grayscale'), same(ThemePalette.mono));
    });

    test('accepts every hex spelling', () {
      for (final input in ['#2563eb', '2563EB', '0xFF2563EB', '0x2563eb']) {
        expect(
          ThemePalette.parse(input)?.primary,
          equals(0xFF2563EB),
          reason: 'failed for "$input"',
        );
      }
    });

    test('expands three-digit shorthand', () {
      expect(ThemePalette.parse('#4af')?.primary, equals(0xFF44AAFF));
    });

    test('returns null for anything else', () {
      for (final input in ['', 'chartreuse', '#12', '#1234567', 'zzzzzz']) {
        expect(
          ThemePalette.parse(input),
          isNull,
          reason: 'accepted "$input"',
        );
      }
    });

    test('a hex palette is identified by its hex', () {
      final palette = ThemePalette.parse('#0F766E')!;
      expect(palette.id, equals('#0f766e'));
      expect(palette.hex, equals('#0f766e'));
    });
  });

  group('fromSeed', () {
    test('keeps the seed as the primary and the 600 stop', () {
      final palette = ThemePalette.fromSeed(seed: 0xFF0D9488);
      expect(palette.primary, equals(0xFF0D9488));
      expect(palette.swatch[600], equals(0xFF0D9488));
    });

    test('tints climb toward white and shades toward black', () {
      final palette = ThemePalette.fromSeed(seed: 0xFF2563EB);
      expect(palette.swatch[50]!, greaterThan(palette.swatch[500]!));
      expect(palette.swatch[900]!, lessThan(palette.swatch[600]!));
    });

    test('picks a foreground that contrasts with the seed', () {
      // Yellow needs dark text, navy needs light text.
      expect(
        ThemePalette.fromSeed(seed: 0xFFFFFF00).onPrimary,
        equals(0xFF111111),
      );
      expect(
        ThemePalette.fromSeed(seed: 0xFF1E3A8A).onPrimary,
        equals(0xFFFFFFFF),
      );
    });

    test('lifts a near-black seed for the dark theme', () {
      final palette = ThemePalette.fromSeed(seed: 0xFF000000);
      expect(palette.primary, equals(0xFF000000));
      expect(palette.primaryDarkMode, equals(0xFFBFBFBF));
      expect(palette.onPrimaryDarkMode, equals(0xFF111111));
    });

    test('leaves a mid-tone seed alone in the dark theme', () {
      final palette = ThemePalette.fromSeed(seed: 0xFF2563EB);
      expect(palette.primaryDarkMode, equals(0xFF2563EB));
    });

    test('derives a secondary by rotating the hue', () {
      // Blue seed lands on violet, which is the pairing the template shipped
      // with before palettes were configurable.
      final palette = ThemePalette.fromSeed(seed: 0xFF2563EB);
      expect(palette.secondary, isNot(equals(palette.primary)));
      expect(ThemePalette.hexOf(palette.secondary), startsWith('#'));
    });

    test('leaves a gray seed gray', () {
      final palette = ThemePalette.fromSeed(seed: 0xFF808080);
      expect(palette.secondary, equals(0xFF808080));
    });
  });

  group('formatting', () {
    test('hexOf drops the alpha channel', () {
      expect(ThemePalette.hexOf(0xFF0F766E), equals('#0f766e'));
      expect(ThemePalette.hexOf(0xFF000000), equals('#000000'));
    });

    test('literalOf writes what generated Dart expects', () {
      expect(ThemePalette.literalOf(0xFF0F766E), equals('0xFF0F766E'));
      expect(ThemePalette.literalOf(0xFF000000), equals('0xFF000000'));
    });
  });
}
