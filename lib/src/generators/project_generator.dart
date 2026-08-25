import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

import '../utils/file_utils.dart';
import 'templates/core_templates.dart';
import 'templates/data_templates.dart';
import 'templates/domain_templates.dart';
import 'templates/feature_templates.dart';
import 'templates/main_template.dart';
import 'templates/pubspec_template.dart';
import 'templates/shared_templates.dart';

/// Orchestrates the generation of all architecture template files.
///
/// Called by [CreateCommand] after the base Flutter project is created.
/// Generates files layer by layer with progress reporting.
class ProjectGenerator {
  ProjectGenerator({
    required this.projectName,
    required this.projectPath,
    required this.org,
    required this.description,
    required Logger logger,
  }) : _logger = logger;

  final String projectName;
  final String projectPath;
  final String org;
  final String description;
  final Logger _logger;

  /// Generates all template files and returns the total file count.
  Future<int> generate() async {
    var totalFiles = 0;

    // --- Overwrite pubspec.yaml with enterprise dependencies ---
    totalFiles += await _generateLayer(
      name: 'Project configuration',
      files: {
        'pubspec.yaml': PubspecTemplate.generate(
          projectName: projectName,
          description: description,
          org: org,
        ),
      },
    );

    // --- App layer ---
    totalFiles += await _generateLayer(
      name: 'App layer (routes, bindings, config, theme)',
      files: MainTemplate.generate(projectName: projectName),
    );

    // --- Core layer ---
    totalFiles += await _generateLayer(
      name: 'Core layer (network, storage, services, utils)',
      files: CoreTemplates.generate(projectName: projectName),
    );

    // --- Data layer ---
    totalFiles += await _generateLayer(
      name: 'Data layer (models, datasources, repositories)',
      files: DataTemplates.generate(projectName: projectName),
    );

    // --- Domain layer ---
    totalFiles += await _generateLayer(
      name: 'Domain layer (entities, repositories, usecases)',
      files: DomainTemplates.generate(projectName: projectName),
    );

    // --- Features layer ---
    totalFiles += await _generateLayer(
      name: 'Features (auth, dashboard, employees, +5 more)',
      files: FeatureTemplates.generate(projectName: projectName),
    );

    // --- Shared layer ---
    totalFiles += await _generateLayer(
      name: 'Shared (widgets, components, dialogs, layouts)',
      files: SharedTemplates.generate(projectName: projectName),
    );

    return totalFiles;
  }

  /// Generates a single layer's files with progress reporting.
  Future<int> _generateLayer({
    required String name,
    required Map<String, String> files,
  }) async {
    final progress = _logger.progress('Generating $name');
    try {
      final count = await FileUtils.createFilesFromMap(projectPath, files);
      progress.complete('$name ($count files)');
      return count;
    } catch (e) {
      progress.fail('Failed to generate $name');
      _logger.err('  Error: $e');
      rethrow;
    }
  }
}
