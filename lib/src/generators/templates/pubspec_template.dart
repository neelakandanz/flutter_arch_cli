import '../../models/project_config.dart';

/// Generates the `pubspec.yaml` for the scaffolded Flutter project.
///
/// The base dependencies are the ones the always-generated `core/` layer
/// imports; everything else comes from the selected add-ons, so a project
/// never ships a package it does not use.
class PubspecTemplate {
  const PubspecTemplate._();

  /// Packages imported by the always-generated layers.
  ///
  /// The local storage package is absent on purpose: it comes from the
  /// chosen `StorageBackend`.
  static const Map<String, String> _baseDependencies = {
    'get': '^4.6.6',
    'dio': '^5.7.0',
    'flutter_secure_storage': '^9.2.2',
    'connectivity_plus': '^6.0.5',
    'logger': '^2.4.0',
    'intl': '^0.19.0',
    'cupertino_icons': '^1.0.8',
  };

  /// Returns the pubspec.yaml content.
  static String generate({required ProjectConfig config}) {
    final dependencies = <String, String>{
      ..._baseDependencies,
      ...config.storage.dependencies,
    };
    final devDependencies = <String, String>{'flutter_lints': '^5.0.0'};
    final sdkDependencies = <String>{};

    for (final addOn in config.addOns) {
      dependencies.addAll(addOn.dependencies);
      devDependencies.addAll(addOn.devDependencies);
      sdkDependencies.addAll(addOn.sdkDependencies);
    }

    final sortedDependencies = dependencies.keys.toList()..sort();
    final sortedDevDependencies = devDependencies.keys.toList()..sort();
    final sortedSdkDependencies = sdkDependencies.toList()..sort();

    final buffer = StringBuffer()
      ..writeln('name: ${config.projectName}')
      ..writeln('description: ${config.description}')
      ..writeln("publish_to: 'none'")
      ..writeln('version: 1.0.0+1')
      ..writeln()
      ..writeln('environment:')
      ..writeln('  sdk: ">=3.5.0 <4.0.0"')
      ..writeln()
      ..writeln('dependencies:')
      ..writeln('  flutter:')
      ..writeln('    sdk: flutter');

    for (final name in sortedSdkDependencies) {
      buffer
        ..writeln('  $name:')
        ..writeln('    sdk: flutter');
    }

    buffer.writeln();
    for (final name in sortedDependencies) {
      buffer.writeln('  $name: ${dependencies[name]}');
    }

    buffer
      ..writeln()
      ..writeln('dev_dependencies:')
      ..writeln('  flutter_test:')
      ..writeln('    sdk: flutter');
    for (final name in sortedDevDependencies) {
      buffer.writeln('  $name: ${devDependencies[name]}');
    }

    buffer
      ..writeln()
      ..writeln('flutter:')
      ..writeln('  uses-material-design: true')
      ..writeln()
      ..writeln('  # assets:')
      ..writeln('  #   - assets/images/')
      ..writeln('  #   - assets/icons/')
      ..writeln()
      ..writeln('  # fonts:')
      ..writeln('  #   - family: Inter')
      ..writeln('  #     fonts:')
      ..writeln('  #       - asset: assets/fonts/Inter-Regular.ttf')
      ..writeln('  #       - asset: assets/fonts/Inter-SemiBold.ttf')
      ..writeln('  #         weight: 600');

    return buffer.toString();
  }
}
