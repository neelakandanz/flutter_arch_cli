import 'package:mason_logger/mason_logger.dart';

import '../models/project_config.dart';
import '../utils/file_utils.dart';
import 'templates/addon_templates.dart';
import 'templates/core_templates.dart';
import 'templates/data_templates.dart';
import 'templates/domain_templates.dart';
import 'templates/feature_templates.dart';
import 'templates/main_template.dart';
import 'templates/pubspec_template.dart';
import 'templates/route_templates.dart';
import 'templates/shared_templates.dart';

/// Orchestrates the generation of all architecture template files.
///
/// Called by [CreateCommand] after the base Flutter project is created.
/// Every layer is derived from [config], so only the selected features and
/// add-ons end up on disk.
class ProjectGenerator {
  ProjectGenerator({
    required this.config,
    required Logger logger,
  }) : _logger = logger;

  final ProjectConfig config;
  final Logger _logger;

  /// Generates all template files and returns the total file count.
  Future<int> generate() async {
    var totalFiles = 0;

    totalFiles += await _generateLayer(
      name: 'Project configuration',
      files: {'pubspec.yaml': PubspecTemplate.generate(config: config)},
    );

    totalFiles += await _generateLayer(
      name: 'App layer (entry point, config, theme)',
      files: MainTemplate.generate(config: config),
    );

    totalFiles += await _generateLayer(
      name: 'Routing (${config.routes.length} routes)',
      files: RouteTemplates.generate(config: config),
    );

    totalFiles += await _generateLayer(
      name: 'Core layer (network, storage, services, utils)',
      files: CoreTemplates.generate(
        projectName: config.projectName,
        storage: config.storage,
      ),
    );

    totalFiles += await _generateLayer(
      name: 'Data layer (models, datasources, repositories)',
      files: DataTemplates.generate(projectName: config.projectName),
    );

    totalFiles += await _generateLayer(
      name: 'Domain layer (entities, repositories, usecases)',
      files: DomainTemplates.generate(projectName: config.projectName),
    );

    totalFiles += await _generateLayer(
      name: 'Features (${_featureSummary()})',
      files: FeatureTemplates.generate(config: config),
    );

    totalFiles += await _generateLayer(
      name: 'Shared (widgets, dialogs, layouts)',
      files: SharedTemplates.generate(config: config),
    );

    if (config.addOns.isNotEmpty) {
      totalFiles += await _generateLayer(
        name: 'Add-ons (${config.addOns.map((a) => a.title).join(', ')})',
        files: AddOnTemplates.generate(config: config),
      );
    }

    return totalFiles;
  }

  String _featureSummary() {
    final titles = config.features.map((feature) => feature.title).toList();
    if (titles.isEmpty) return 'none selected';
    if (titles.length <= 3) return titles.join(', ');
    return '${titles.take(3).join(', ')}, +${titles.length - 3} more';
  }

  /// Generates a single layer's files with progress reporting.
  Future<int> _generateLayer({
    required String name,
    required Map<String, String> files,
  }) async {
    if (files.isEmpty) return 0;

    final progress = _logger.progress('Generating $name');
    try {
      final count = await FileUtils.createFilesFromMap(
        config.projectPath,
        files,
      );
      progress.complete('$name ($count files)');
      return count;
    } catch (e) {
      progress.fail('Failed to generate $name');
      _logger.err('  Error: $e');
      rethrow;
    }
  }
}
