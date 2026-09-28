import 'dart:io';

import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

import '../config/catalog.dart';
import '../config/cli_defaults.dart';
import '../models/add_on.dart';
import '../models/feature.dart';
import '../models/project_config.dart';
import '../models/storage_backend.dart';
import '../models/theme_palette.dart';
import '../utils/string_utils.dart';

/// Step-by-step interactive configuration for `flutter-arch create`.
///
/// Every question is skipped when the corresponding CLI flag was supplied, so
/// the wizard degrades cleanly into a fully scriptable command. Returns `null`
/// if the user declines the final confirmation.
class CreateWizard {
  CreateWizard({required Logger logger}) : _logger = logger;

  final Logger _logger;

  /// Runs the wizard and returns the resolved configuration.
  ///
  /// Any non-null argument is treated as already answered. When [interactive]
  /// is `false` no questions are asked and defaults fill the gaps.
  ProjectConfig? run({
    required bool interactive,
    String? projectName,
    String? org,
    String? description,
    String? presetId,
    Set<String>? featureIds,
    Set<String>? addOnIds,
    ThemePalette? palette,
    StorageBackend? storage,
    bool? initGit,
    bool? runPubGet,
  }) {
    final defaults = CliDefaults.load();

    if (interactive) {
      _logger
        ..info('')
        ..info(lightCyan.wrap('🏗️  flutter-arch — new project')!)
        ..info(darkGray.wrap('   Answer a few questions, or press Ctrl+C '
            'to cancel.')!)
        ..info('');
    }

    // --- Step 1: Project name ---
    final name = projectName ?? _promptProjectName(interactive);
    if (name == null) return null;

    // --- Step 2: Organization ---
    // Remembered values only ever pre-fill a prompt. An unattended run
    // depends on flags and fixed defaults, never on this machine's history.
    const fallbackOrg = 'com.example';
    final resolvedOrg = org ??
        (interactive ? _promptOrg(defaults.org ?? fallbackOrg) : fallbackOrg);

    // --- Step 3: Description ---
    final defaultDescription =
        'A new Flutter project built with enterprise architecture.';
    final String resolvedDescription = description ??
        (interactive
            ? _step<String>(3, 'Description', () {
                final value = _logger.prompt(
                  'Project description:',
                  defaultValue: defaultDescription,
                );
                return value.trim().isEmpty ? defaultDescription : value.trim();
              })
            : defaultDescription);

    // --- Step 4: Preset ---
    final preset = _resolvePreset(
      presetId: presetId,
      remembered: defaults.preset,
      interactive: interactive,
      // Explicit feature flags mean the caller already knows what it wants.
      skip: featureIds != null && addOnIds != null,
    );

    // --- Step 5: Features ---
    final selectedFeatures = featureIds ??
        (interactive && preset.isCustom
            ? _promptFeatures(preset.featureIds)
            : preset.featureIds);

    // --- Step 6: Add-ons ---
    final selectedAddOns = addOnIds ??
        (interactive && preset.isCustom
            ? _promptAddOns(preset.addOnIds)
            : preset.addOnIds);

    // --- Step 7: Theme color ---
    final resolvedPalette = palette ??
        (interactive
            ? _promptPalette(
                ThemePalette.parse(defaults.color ?? '') ?? ThemePalette.mono,
              )
            : ThemePalette.mono);

    // --- Step 8: Local storage ---
    final resolvedStorage = storage ??
        (interactive
            ? _promptStorage(
                StorageBackend.parse(defaults.storage ?? '') ??
                    StorageBackend.fallback,
              )
            : StorageBackend.fallback);

    // --- Step 9: Extras ---
    var resolvedGit = initGit;
    var resolvedPubGet = runPubGet;
    if (interactive && (resolvedGit == null || resolvedPubGet == null)) {
      _stepHeader(9, 'Extras');
      resolvedGit ??= _logger.confirm(
        'Initialize a git repository?',
        defaultValue: true,
      );
      resolvedPubGet ??= _logger.confirm(
        'Run "flutter pub get" after generating?',
        defaultValue: true,
      );
      _logger.info('');
    }

    final config = ProjectConfig(
      projectName: name,
      projectPath: p.join(Directory.current.path, name),
      org: resolvedOrg,
      description: resolvedDescription,
      featureIds: selectedFeatures,
      addOnIds: selectedAddOns,
      palette: resolvedPalette,
      storage: resolvedStorage,
      initGit: resolvedGit ?? true,
      runPubGet: resolvedPubGet ?? true,
    );

    // --- Summary + confirmation ---
    _printSummary(config, preset);
    if (interactive) {
      final proceed = _logger.confirm(
        lightYellow.wrap('Create this project?')!,
        defaultValue: true,
      );
      _logger.info('');
      if (!proceed) {
        _logger
          ..info(darkGray.wrap('Cancelled. Nothing was created.')!)
          ..info('');
        return null;
      }

      CliDefaults(
        org: resolvedOrg,
        preset: preset.id,
        color: resolvedPalette.id,
        storage: resolvedStorage.id,
      ).save();
    }

    return config;
  }

  // ── Individual questions ────────────────────────────────────────

  String? _promptProjectName(bool interactive) {
    if (!interactive) return null;

    _stepHeader(1, 'Project name');
    while (true) {
      final input = _logger.prompt('Project name:').trim();
      final error = StringUtils.validatePackageName(input);
      if (error != null) {
        _logger.err('  $error');
        continue;
      }
      if (Directory(p.join(Directory.current.path, input)).existsSync()) {
        _logger.err('  Directory "$input" already exists. Pick another name.');
        continue;
      }
      _logger.info('');
      return input;
    }
  }

  String _promptOrg(String fallback) {
    _stepHeader(2, 'Organization');
    while (true) {
      final input = _logger
          .prompt('Organization (reverse domain):', defaultValue: fallback)
          .trim();
      final value = input.isEmpty ? fallback : input;
      if (!RegExp(r'^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$').hasMatch(value)) {
        _logger.err(
          '  Use reverse domain notation, e.g. com.mycompany.',
        );
        continue;
      }
      _logger.info('');
      return value;
    }
  }

  Preset _resolvePreset({
    required String? presetId,
    required String? remembered,
    required bool interactive,
    required bool skip,
  }) {
    if (presetId != null) {
      final preset = Catalog.presetById(presetId);
      if (preset != null) return preset;
      _logger.warn(
        'Unknown preset "$presetId". Falling back to "starter".',
      );
      return Catalog.starter;
    }

    if (!interactive || skip) return Catalog.starter;

    _stepHeader(4, 'Template preset');
    final choice = _logger.chooseOne<Preset>(
      'Which preset do you want to start from?',
      choices: Catalog.presets,
      defaultValue: Catalog.presetById(remembered ?? '') ?? Catalog.starter,
      display: (preset) =>
          '${preset.title.padRight(11)} ${darkGray.wrap(preset.description)}',
    );
    _logger.info('');
    return choice;
  }

  Set<String> _promptFeatures(Set<String> defaults) {
    _stepHeader(5, 'Features');
    _logger.info(
      darkGray.wrap('   Space to toggle, Enter to confirm.')!,
    );

    while (true) {
      final selected = _logger.chooseAny<Feature>(
        'Which screens should be generated?',
        choices: Catalog.features,
        defaultValues:
            Catalog.features.where((f) => defaults.contains(f.id)).toList(),
        display: (feature) => '${feature.group.padRight(15)}'
            '${feature.title.padRight(28)}'
            '${darkGray.wrap(feature.description)}',
      );

      if (selected.isEmpty) {
        // An empty selection would generate an app with no routes at all.
        _logger.err('  Pick at least one screen.');
        continue;
      }

      final ids = selected.map((f) => f.id).toSet();
      final resolved = ProjectConfig.resolveDependencies(ids);
      final added = resolved.difference(ids);
      if (added.isNotEmpty) {
        final titles =
            added.map((id) => Catalog.featureById(id)?.title ?? id).join(', ');
        _logger.info(darkGray.wrap('   Also including required: $titles')!);
      }
      _logger.info('');
      return resolved;
    }
  }

  Set<String> _promptAddOns(Set<String> defaults) {
    _stepHeader(6, 'Add-ons');
    _logger.info(
      darkGray.wrap('   Space to toggle, Enter to confirm.')!,
    );

    final selected = _logger.chooseAny<AddOn>(
      'Which infrastructure add-ons should be included?',
      choices: Catalog.addOns,
      defaultValues:
          Catalog.addOns.where((a) => defaults.contains(a.id)).toList(),
      display: (addOn) => '${addOn.title.padRight(26)}'
          '${darkGray.wrap(addOn.description)}',
    );
    _logger.info('');
    return selected.map((a) => a.id).toSet();
  }

  /// Asks for a theme color, offering a custom hex as the last choice.
  ThemePalette _promptPalette(ThemePalette fallback) {
    _stepHeader(7, 'Theme color');

    const customLabel = 'Custom…';
    final choices = [...ThemePalette.all.map((p) => p.title), customLabel];

    final choice = _logger.chooseOne<String>(
      'Which theme color should the app use?',
      choices: choices,
      defaultValue: fallback.title,
      display: (title) {
        if (title == customLabel) {
          return '${title.padRight(13)}'
              '${darkGray.wrap('Enter your own hex code')}';
        }
        final palette = ThemePalette.all.firstWhere((p) => p.title == title);
        return '${palette.title.padRight(13)}${palette.hex.padRight(10)}'
            '${darkGray.wrap(palette.description)}';
      },
    );

    if (choice != customLabel) {
      _logger.info('');
      return ThemePalette.all.firstWhere((p) => p.title == choice);
    }

    while (true) {
      final input = _logger.prompt(
        'Hex color (e.g. #0f766e):',
        defaultValue: fallback.hex,
      );
      final seed = ThemePalette.tryParseHex(input);
      if (seed == null) {
        _logger.err('  Not a hex color. Try something like "#0f766e".');
        continue;
      }
      _logger.info('');
      return ThemePalette.fromSeed(seed: seed);
    }
  }

  StorageBackend _promptStorage(StorageBackend fallback) {
    _stepHeader(8, 'Local storage');
    final choice = _logger.chooseOne<StorageBackend>(
      'Which package should back local storage?',
      choices: StorageBackend.values,
      defaultValue: fallback,
      display: (backend) => '${backend.title.padRight(10)} '
          '${darkGray.wrap(backend.description)}',
    );
    _logger.info('');
    return choice;
  }

  // ── Output helpers ──────────────────────────────────────────────

  void _stepHeader(int step, String title) {
    _logger.info('${lightCyan.wrap('▸ Step $step')} — $title');
  }

  T _step<T>(int step, String title, T Function() body) {
    _stepHeader(step, title);
    final result = body();
    _logger.info('');
    return result;
  }

  void _printSummary(ProjectConfig config, Preset preset) {
    final featureTitles = config.features.map((f) => f.title).toList();
    final addOnTitles = config.addOns.map((a) => a.title).toList();

    _logger
      ..info(lightYellow.wrap('── Summary ─────────────────────────────')!)
      ..info('  Project       ${config.projectName}')
      ..info('  Organization  ${config.org}')
      ..info('  Preset        ${preset.title}')
      ..info('  Initial route /${config.initialRoute}')
      ..info('  Features (${featureTitles.length})  '
          '${featureTitles.isEmpty ? '—' : featureTitles.join(', ')}')
      ..info('  Add-ons (${addOnTitles.length})   '
          '${addOnTitles.isEmpty ? '—' : addOnTitles.join(', ')}')
      ..info('  Theme color   ${config.palette.title} '
          '(${config.palette.hex})')
      ..info('  Storage       ${config.storage.title}')
      ..info('  Git init      ${config.initGit ? 'yes' : 'no'}')
      ..info('  pub get       ${config.runPubGet ? 'yes' : 'no'}')
      ..info(lightYellow.wrap('────────────────────────────────────────')!)
      ..info('');
  }
}
