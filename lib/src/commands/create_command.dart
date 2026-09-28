import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

import '../config/catalog.dart';
import '../generators/project_generator.dart';
import '../models/project_config.dart';
import '../models/storage_backend.dart';
import '../models/theme_palette.dart';
import '../utils/string_utils.dart';
import 'create_wizard.dart';

/// The `create` command for scaffolding a new Flutter project.
///
/// Run with no flags it walks the user through a step-by-step wizard; supply
/// flags (or `--yes`) and it runs unattended, which is what CI wants.
///
/// ```bash
/// flutter-arch create                     # interactive
/// flutter-arch create my_app --yes        # starter preset, no questions
/// flutter-arch create my_app -p custom -f splash,login,home
/// ```
class CreateCommand extends Command<int> {
  CreateCommand({Logger? logger}) : _logger = logger ?? Logger() {
    argParser
      ..addOption(
        'org',
        abbr: 'o',
        help: 'The organization identifier (reverse domain notation).',
      )
      ..addOption(
        'description',
        abbr: 'd',
        help: 'The project description.',
      )
      ..addOption(
        'preset',
        abbr: 'p',
        help: 'Template preset to start from.',
        allowed: Catalog.presets.map((preset) => preset.id),
        allowedHelp: {
          for (final preset in Catalog.presets) preset.id: preset.description,
        },
      )
      ..addOption(
        'features',
        abbr: 'f',
        help: 'Comma-separated feature ids, or "all". '
            'Overrides the preset. See --list.',
      )
      ..addOption(
        'add-ons',
        abbr: 'a',
        help: 'Comma-separated add-on ids, "all", or "none". '
            'Overrides the preset. See --list.',
      )
      ..addOption(
        'color',
        abbr: 'c',
        help: 'Theme color: a palette name (${_paletteNames()}) '
            'or a hex code such as "#2563eb". Defaults to mono.',
      )
      ..addOption(
        'storage',
        abbr: 's',
        help: 'Package behind the generated LocalStorage wrapper. '
            'Defaults to ${StorageBackend.fallback.id}.',
        allowed: StorageBackend.values.map((backend) => backend.id),
        allowedHelp: {
          for (final backend in StorageBackend.values)
            backend.id: backend.description,
        },
      )
      ..addFlag(
        'list',
        negatable: false,
        help: 'List every available preset, feature, add-on, and theme '
            'color, then exit.',
      )
      ..addFlag(
        'yes',
        abbr: 'y',
        negatable: false,
        help: 'Skip all prompts and accept the defaults.',
      )
      ..addFlag(
        'git',
        defaultsTo: true,
        help: 'Initialize a git repository.',
      )
      ..addFlag(
        'pub-get',
        defaultsTo: true,
        help: 'Run "flutter pub get" after generating.',
      );
  }

  final Logger _logger;

  @override
  String get name => 'create';

  @override
  String get description =>
      'Create a new Flutter project with enterprise architecture template.';

  @override
  String get invocation => 'flutter-arch create [project_name] [options]';

  @override
  Future<int> run() async {
    final results = argResults!;

    if (results['list'] == true) {
      _printCatalog();
      return ExitCode.success.code;
    }

    // --- Validate positional arguments ---
    final rest = results.rest;
    if (rest.length > 1) {
      _logger
        ..err('Too many arguments. Only one project name is allowed.')
        ..info('Usage: $invocation');
      return ExitCode.usage.code;
    }

    final projectName = rest.isEmpty ? null : rest.first;
    if (projectName != null) {
      final validationError = StringUtils.validatePackageName(projectName);
      if (validationError != null) {
        _logger.err(validationError);
        return ExitCode.usage.code;
      }
    }

    // Prompts need a real terminal; without one every question must already
    // be answered by a flag.
    final interactive =
        results['yes'] != true && stdin.hasTerminal && stdout.hasTerminal;

    if (projectName == null && !interactive) {
      _logger
        ..err('No project name specified.')
        ..info('Usage: $invocation');
      return ExitCode.usage.code;
    }

    if (projectName != null &&
        await Directory(p.join(Directory.current.path, projectName)).exists()) {
      _logger.err(
        'Directory "$projectName" already exists. '
        'Please choose a different name or delete the existing directory.',
      );
      return ExitCode.cantCreate.code;
    }

    // --- Resolve selections ---
    Set<String>? featureIds;
    if (results['features'] != null) {
      featureIds = _parseIds(
        results['features'] as String,
        known: Catalog.features.map((feature) => feature.id).toSet(),
        label: 'feature',
      );
      if (featureIds == null) return ExitCode.usage.code;
    }

    Set<String>? addOnIds;
    if (results['add-ons'] != null) {
      addOnIds = _parseIds(
        results['add-ons'] as String,
        known: Catalog.addOns.map((addOn) => addOn.id).toSet(),
        label: 'add-on',
      );
      if (addOnIds == null) return ExitCode.usage.code;
    }

    ThemePalette? palette;
    if (results['color'] != null) {
      palette = ThemePalette.parse(results['color'] as String);
      if (palette == null) {
        _logger
          ..err('Unknown color "${results['color']}".')
          ..info('Use a palette name (${_paletteNames()}) '
              'or a hex code such as "#2563eb".');
        return ExitCode.usage.code;
      }
    }

    final config = CreateWizard(logger: _logger).run(
      interactive: interactive,
      projectName: projectName,
      org: results.wasParsed('org') ? results['org'] as String : null,
      description: results.wasParsed('description')
          ? results['description'] as String
          : null,
      presetId: results['preset'] as String?,
      featureIds: featureIds,
      addOnIds: addOnIds,
      palette: palette,
      storage: results['storage'] == null
          ? null
          : StorageBackend.parse(results['storage'] as String),
      initGit: results.wasParsed('git') ? results['git'] as bool : null,
      runPubGet:
          results.wasParsed('pub-get') ? results['pub-get'] as bool : null,
    );

    if (config == null) return ExitCode.success.code;

    // Without at least one screen there are no routes, and the generated
    // app_pages.dart would reference an initial route that does not exist.
    if (config.featureIds.isEmpty) {
      _logger
        ..err('At least one feature must be selected.')
        ..info('Run "flutter-arch create --list" to see valid ids.');
      return ExitCode.usage.code;
    }

    return _generate(config);
  }

  // ── Generation pipeline ─────────────────────────────────────────

  Future<int> _generate(ProjectConfig config) async {
    _logger
      ..info(
        lightCyan.wrap(
          '🏗️  Creating ${config.projectName}',
        )!,
      )
      ..info('');

    // --- Step 1: Create the base Flutter project ---
    final flutterProgress = _logger.progress('Creating Flutter project');
    try {
      final result = await Process.run(
        'flutter',
        [
          'create',
          '--org',
          config.org,
          '--project-name',
          config.projectName,
          '--description',
          config.description,
          // The generated pubspec replaces Flutter's, so resolving twice
          // would be wasted time.
          '--no-pub',
          config.projectPath,
        ],
        runInShell: true,
      );

      if (result.exitCode != 0) {
        flutterProgress.fail('Failed to create Flutter project');
        _logger.err('${result.stderr}');
        return ExitCode.software.code;
      }
      flutterProgress.complete('Flutter project created');
    } catch (_) {
      flutterProgress.fail('Flutter not found in PATH');
      _logger.err(
        'Please ensure Flutter is installed and available in your PATH.',
      );
      return ExitCode.unavailable.code;
    }

    // --- Step 2: Remove the boilerplate we are about to replace ---
    final cleanProgress = _logger.progress('Cleaning default boilerplate');
    try {
      for (final relative in const [
        ['lib', 'main.dart'],
        ['test', 'widget_test.dart'],
      ]) {
        final file = File(p.joinAll([config.projectPath, ...relative]));
        if (await file.exists()) await file.delete();
      }
      cleanProgress.complete('Default boilerplate cleaned');
    } catch (_) {
      cleanProgress.fail('Warning: could not clean boilerplate');
    }

    // --- Step 3: Generate the architecture ---
    final fileCount = await ProjectGenerator(
      config: config,
      logger: _logger,
    ).generate();

    // --- Step 4: Resolve dependencies ---
    if (config.runPubGet) {
      final pubProgress = _logger.progress('Resolving dependencies');
      try {
        final pubResult = await Process.run(
          'flutter',
          ['pub', 'get'],
          workingDirectory: config.projectPath,
          runInShell: true,
        );
        if (pubResult.exitCode == 0) {
          pubProgress.complete('Dependencies resolved');
        } else {
          pubProgress.fail('Could not resolve dependencies');
          _logger.warn('Run "flutter pub get" manually in the project.');
        }
      } catch (_) {
        pubProgress.fail('Could not resolve dependencies');
      }
    }

    // --- Step 5: Initialize git ---
    if (config.initGit) {
      final gitProgress = _logger.progress('Initializing git repository');
      try {
        final gitResult = await Process.run(
          'git',
          ['init'],
          workingDirectory: config.projectPath,
          runInShell: true,
        );
        if (gitResult.exitCode == 0) {
          gitProgress.complete('Git repository initialized');
        } else {
          gitProgress.fail('Could not initialize git repository');
        }
      } catch (_) {
        gitProgress.fail('Git not found in PATH');
      }
    }

    _printSuccess(config, fileCount);
    return ExitCode.success.code;
  }

  // ── Output ──────────────────────────────────────────────────────

  void _printSuccess(ProjectConfig config, int fileCount) {
    const dollar = r'$';
    final runCommand = config.hasAddOn('flavors')
        ? 'flutter run -t lib/main_dev.dart'
        : 'flutter run';

    _logger
      ..info('')
      ..info(lightGreen.wrap('✅ Project created successfully!')!)
      ..info('')
      ..info('   ${lightCyan.wrap('📁 Location:')} ${config.projectPath}')
      ..info('   ${lightCyan.wrap('📄 Files:')}    $fileCount generated')
      ..info('   ${lightCyan.wrap('🚏 Opens at:')} /${config.initialRoute}')
      ..info('   ${lightCyan.wrap('🎨 Theme:')}    '
          '${config.palette.title} (${config.palette.hex})')
      ..info('   ${lightCyan.wrap('💾 Storage:')}  ${config.storage.title}')
      ..info('')
      ..info(lightYellow.wrap('   Next steps:')!)
      ..info('   ${darkGray.wrap(dollar)} cd ${config.projectName}')
      ..info(
        '   ${darkGray.wrap(dollar)} '
        '${config.runPubGet ? '' : 'flutter pub get && '}$runCommand',
      )
      ..info('');
  }

  void _printCatalog() {
    _logger
      ..info('')
      ..info(lightCyan.wrap('Presets')!);
    for (final preset in Catalog.presets) {
      _logger.info(
        '  ${preset.id.padRight(18)}${darkGray.wrap(preset.description)}',
      );
    }

    _logger
      ..info('')
      ..info(lightCyan.wrap('Features  (--features)')!);
    var group = '';
    for (final feature in Catalog.features) {
      if (feature.group != group) {
        group = feature.group;
        _logger.info('  ${lightYellow.wrap(group)}');
      }
      _logger.info(
        '    ${feature.id.padRight(18)}${darkGray.wrap(feature.description)}',
      );
    }

    _logger
      ..info('')
      ..info(lightCyan.wrap('Add-ons  (--add-ons)')!);
    for (final addOn in Catalog.addOns) {
      _logger.info(
        '    ${addOn.id.padRight(18)}${darkGray.wrap(addOn.description)}',
      );
    }

    _logger
      ..info('')
      ..info(lightCyan.wrap('Theme colors  (--color)')!);
    for (final palette in ThemePalette.all) {
      _logger.info(
        '    ${palette.id.padRight(18)}${palette.hex.padRight(10)}'
        '${darkGray.wrap(palette.description)}',
      );
    }
    _logger
      ..info(
        darkGray.wrap('    Any hex code also works, e.g. --color "#0f766e".')!,
      )
      ..info('')
      ..info(lightCyan.wrap('Local storage  (--storage)')!);
    for (final backend in StorageBackend.values) {
      _logger.info(
        '    ${backend.id.padRight(18)}${darkGray.wrap(backend.description)}',
      );
    }
    _logger.info('');
  }

  /// Comma-separated palette ids, for help text and error messages.
  static String _paletteNames() =>
      ThemePalette.all.map((palette) => palette.id).join(', ');

  // ── Helpers ─────────────────────────────────────────────────────

  /// Parses a comma-separated id list.
  ///
  /// Returns `null` (after logging) when an id is unknown, so the caller can
  /// exit with a usage error instead of silently generating the wrong thing.
  Set<String>? _parseIds(
    String raw, {
    required Set<String> known,
    required String label,
  }) {
    final trimmed = raw.trim().toLowerCase();
    if (trimmed == 'all') return known;
    if (trimmed == 'none') return <String>{};

    final ids = trimmed
        .split(',')
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet();

    final unknown = ids.difference(known);
    if (unknown.isNotEmpty) {
      _logger
        ..err('Unknown $label id: ${unknown.join(', ')}')
        ..info('Run "flutter-arch create --list" to see valid ids.');
      return null;
    }

    return ids;
  }
}
