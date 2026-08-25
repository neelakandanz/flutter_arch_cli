import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

import '../generators/project_generator.dart';
import '../utils/string_utils.dart';

/// The `create` command for scaffolding a new Flutter project
/// with enterprise architecture.
///
/// Usage:
/// ```bash
/// flutter-arch create <project_name> [--org com.example] [--description "..."]
/// ```
class CreateCommand extends Command<int> {
  CreateCommand({Logger? logger}) : _logger = logger ?? Logger() {
    argParser
      ..addOption(
        'org',
        abbr: 'o',
        help: 'The organization identifier (reverse domain notation).',
        defaultsTo: 'com.example',
      )
      ..addOption(
        'description',
        abbr: 'd',
        help: 'The project description.',
      )
      ..addFlag(
        'no-git',
        negatable: false,
        help: 'Skip git initialization.',
        defaultsTo: false,
      );
  }

  final Logger _logger;

  @override
  String get name => 'create';

  @override
  String get description =>
      'Create a new Flutter project with enterprise architecture template.';

  @override
  String get invocation => 'flutter-arch create <project_name>';

  @override
  Future<int> run() async {
    // --- Validate arguments ---
    final args = argResults!.rest;
    if (args.isEmpty) {
      _logger.err('No project name specified.');
      _logger.info('Usage: $invocation');
      return ExitCode.usage.code;
    }

    if (args.length > 1) {
      _logger.err('Too many arguments. Only one project name is allowed.');
      _logger.info('Usage: $invocation');
      return ExitCode.usage.code;
    }

    final projectName = args.first;
    final validationError = StringUtils.validatePackageName(projectName);
    if (validationError != null) {
      _logger.err(validationError);
      return ExitCode.usage.code;
    }

    final org = argResults!['org'] as String;
    final description = argResults!['description'] as String? ??
        'A new Flutter project built with enterprise architecture.';
    final skipGit = argResults!['no-git'] as bool;

    final projectPath = p.join(Directory.current.path, projectName);

    // --- Check if directory already exists ---
    if (await Directory(projectPath).exists()) {
      _logger.err(
        'Directory "$projectName" already exists. '
        'Please choose a different name or delete the existing directory.',
      );
      return ExitCode.cantCreate.code;
    }

    // --- Print header ---
    _logger
      ..info('')
      ..info(
        lightCyan.wrap(
          '🏗️  Creating enterprise Flutter project: $projectName',
        )!,
      )
      ..info(darkGray.wrap('   Organization: $org')!)
      ..info('');

    // --- Step 1: Create Flutter project ---
    final flutterProgress = _logger.progress('Creating Flutter project');
    try {
      final flutterArgs = [
        'create',
        '--org',
        org,
        '--project-name',
        projectName,
        '--description',
        description,
        if (skipGit) '--no-pub',
        projectPath,
      ];

      final result = await Process.run(
        'flutter',
        flutterArgs,
        runInShell: true,
      );

      if (result.exitCode != 0) {
        flutterProgress.fail('Failed to create Flutter project');
        _logger.err('${result.stderr}');
        return ExitCode.software.code;
      }

      flutterProgress.complete('Flutter project created');
    } catch (e) {
      flutterProgress.fail('Flutter not found in PATH');
      _logger.err(
        'Please ensure Flutter is installed and available in your PATH.',
      );
      return ExitCode.unavailable.code;
    }

    // --- Step 2: Clean default boilerplate ---
    final cleanProgress = _logger.progress('Cleaning default boilerplate');
    try {
      final filesToDelete = [
        p.join(projectPath, 'lib', 'main.dart'),
        p.join(projectPath, 'test', 'widget_test.dart'),
      ];
      for (final filePath in filesToDelete) {
        final file = File(filePath);
        if (await file.exists()) {
          await file.delete();
        }
      }
      cleanProgress.complete('Default boilerplate cleaned');
    } catch (e) {
      cleanProgress.fail('Warning: Could not clean boilerplate');
    }

    // --- Step 3: Generate architecture template ---
    final generator = ProjectGenerator(
      projectName: projectName,
      projectPath: projectPath,
      org: org,
      description: description,
      logger: _logger,
    );

    final fileCount = await generator.generate();

    // --- Step 4: Run pub get ---
    final pubProgress = _logger.progress('Resolving dependencies');
    try {
      final pubResult = await Process.run(
        'flutter',
        ['pub', 'get'],
        workingDirectory: projectPath,
        runInShell: true,
      );

      if (pubResult.exitCode == 0) {
        pubProgress.complete('Dependencies resolved');
      } else {
        pubProgress.fail('Could not resolve dependencies');
        _logger.warn(
          'Run "flutter pub get" manually in the project directory.',
        );
      }
    } catch (e) {
      pubProgress.fail('Could not resolve dependencies');
    }

    // --- Success summary ---
    const dollar = '\$';
    _logger
      ..info('')
      ..info(lightGreen.wrap('✅ Project created successfully!')!)
      ..info('')
      ..info('   ${lightCyan.wrap('📁 Location:')} $projectPath')
      ..info('   ${lightCyan.wrap('📄 Files:')} $fileCount files generated')
      ..info('')
      ..info(lightYellow.wrap('   Next steps:')!)
      ..info('   ${darkGray.wrap(dollar)} cd $projectName')
      ..info('   ${darkGray.wrap(dollar)} flutter run')
      ..info('');

    return ExitCode.success.code;
  }
}
