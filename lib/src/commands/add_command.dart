import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

import '../generators/route_registrar.dart';
import '../generators/templates/feature_scaffold_template.dart';
import '../utils/file_utils.dart';
import '../utils/project_locator.dart';
import '../utils/string_utils.dart';

/// The `add` command group, for extending a project after it was created.
class AddCommand extends Command<int> {
  AddCommand({Logger? logger}) {
    addSubcommand(AddFeatureCommand(logger: logger));
  }

  @override
  String get name => 'add';

  @override
  String get description => 'Add code to an existing flutter_archx project.';

  @override
  String get invocation => 'flutter-arch add <subcommand> [arguments]';
}

/// Scaffolds a new feature module and wires its route in.
///
/// ```bash
/// flutter-arch add feature reports
/// ```
///
/// Creates `lib/features/reports/` (binding, controller, view, models,
/// widgets) and registers `/reports` in `app_routes.dart` and
/// `app_pages.dart` — the two files you would otherwise edit by hand for
/// every new screen.
class AddFeatureCommand extends Command<int> {
  AddFeatureCommand({Logger? logger}) : _logger = logger ?? Logger() {
    argParser
      ..addFlag(
        'route',
        defaultsTo: true,
        help: 'Register the feature in app_routes.dart and app_pages.dart.',
      )
      ..addOption(
        'path',
        help: 'Route path to register.',
        valueHelp: '/reports',
      );
  }

  final Logger _logger;

  @override
  String get name => 'feature';

  @override
  String get description => 'Scaffold a feature module and register its route.';

  @override
  String get invocation => 'flutter-arch add feature <feature_name>';

  @override
  Future<int> run() async {
    final rest = argResults!.rest;
    if (rest.isEmpty) {
      _logger
        ..err('No feature name specified.')
        ..info('Usage: $invocation');
      return ExitCode.usage.code;
    }
    if (rest.length > 1) {
      _logger
        ..err('Too many arguments. Only one feature name is allowed.')
        ..info('Usage: $invocation');
      return ExitCode.usage.code;
    }

    // Reuse package-name rules: a feature name becomes a Dart folder and
    // identifier, so the same constraints apply.
    final featureName = StringUtils.toSnakeCase(rest.first);
    final validationError = StringUtils.validatePackageName(featureName);
    if (validationError != null) {
      _logger.err(validationError.replaceAll('Project name', 'Feature name'));
      return ExitCode.usage.code;
    }

    // --- Locate the project ---
    final project = ProjectLocator.locate(Directory.current.path);
    if (project == null) {
      _logger
        ..err('No pubspec.yaml found in this directory or any parent.')
        ..info('Run this command from inside a Flutter project.');
      return ExitCode.usage.code;
    }

    final featureDir =
        Directory(p.join(project.root, 'lib', 'features', featureName));
    if (featureDir.existsSync()) {
      _logger.err(
        'lib/features/$featureName already exists. '
        'Pick another name or delete the existing folder.',
      );
      return ExitCode.cantCreate.code;
    }

    _logger
      ..info('')
      ..info(
        lightCyan.wrap('🧩 Adding feature "$featureName" '
            'to ${project.packageName}')!,
      )
      ..info('');

    // --- Generate the feature files ---
    final files = FeatureScaffoldTemplate.generate(featureName: featureName);
    final filesProgress =
        _logger.progress('Creating lib/features/$featureName');
    int fileCount;
    try {
      fileCount = await FileUtils.createFilesFromMap(project.root, files);
      filesProgress.complete('lib/features/$featureName ($fileCount files)');
    } catch (e) {
      filesProgress.fail('Failed to create feature files');
      _logger.err('  Error: $e');
      return ExitCode.software.code;
    }

    // --- Register the route ---
    if (argResults!['route'] != true) {
      _printSummary(featureName, fileCount, registered: false);
      return ExitCode.success.code;
    }

    var route = FeatureScaffoldTemplate.routeFor(featureName);
    final customPath = argResults!['path'] as String?;
    if (customPath != null) {
      final trimmed = customPath.trim();
      route = route.copyWith(
        path: trimmed.startsWith('/') ? trimmed : '/$trimmed',
      );
    }

    final routeProgress = _logger.progress('Registering route ${route.path}');
    final result = await RouteRegistrar(project: project).register(route);

    if (result.alreadyRegistered) {
      routeProgress.complete('Route ${route.path} was already registered');
    } else if (result.isComplete) {
      routeProgress.complete(
        'Route ${route.path} registered in app_routes.dart and app_pages.dart',
      );
    } else {
      routeProgress.fail('Could not register the route automatically');
      for (final warning in result.warnings) {
        _logger.warn('  $warning');
      }
      if (result.manualSnippet != null) {
        _logger
          ..info('')
          ..info(lightYellow.wrap('  Add this by hand:')!)
          ..info(darkGray.wrap(result.manualSnippet!)!);
      }
    }

    _printSummary(
      featureName,
      fileCount,
      registered: result.isComplete || result.alreadyRegistered,
      routePath: route.path,
    );
    return ExitCode.success.code;
  }

  void _printSummary(
    String featureName,
    int fileCount, {
    required bool registered,
    String? routePath,
  }) {
    final className = StringUtils.toPascalCase(featureName);

    _logger
      ..info('')
      ..info(lightGreen.wrap('✅ Feature "$featureName" added')!)
      ..info('')
      ..info('   ${lightCyan.wrap('📁 Folder:')} '
          'lib/features/$featureName ($fileCount files)');

    if (registered && routePath != null) {
      _logger
        ..info('   ${lightCyan.wrap('🚏 Route:')}  $routePath')
        ..info('')
        ..info(lightYellow.wrap('   Navigate to it with:')!)
        ..info('   ${darkGray.wrap('Get.toNamed(AppRoutes.'
            '${StringUtils.toCamelCase(featureName)});')}');
    } else {
      _logger
        ..info('')
        ..info(lightYellow.wrap('   Next:')!)
        ..info('   ${darkGray.wrap('Register ${className}View in '
            'lib/app/routes/app_pages.dart')}');
    }
    _logger.info('');
  }
}
