import 'dart:io';

import 'package:path/path.dart' as p;

/// An existing Flutter project that `add` commands operate on.
class ProjectInfo {
  const ProjectInfo({required this.root, required this.packageName});

  /// Absolute path to the directory containing `pubspec.yaml`.
  final String root;

  /// The package name declared in `pubspec.yaml`.
  final String packageName;

  /// Absolute path to the project's `lib/` directory.
  String get libPath => p.join(root, 'lib');

  /// Absolute path to `lib/app/routes/app_routes.dart`.
  String get appRoutesPath =>
      p.join(root, 'lib', 'app', 'routes', 'app_routes.dart');

  /// Absolute path to `lib/app/routes/app_pages.dart`.
  String get appPagesPath =>
      p.join(root, 'lib', 'app', 'routes', 'app_pages.dart');

  /// Whether the project has the generated routing layer to register into.
  bool get hasRoutingLayer =>
      File(appRoutesPath).existsSync() && File(appPagesPath).existsSync();
}

/// Finds the Flutter project that the current working directory sits inside.
class ProjectLocator {
  const ProjectLocator._();

  /// Walks up from [startDirectory] looking for a `pubspec.yaml`.
  ///
  /// Returns `null` when none is found, so commands can fail with a clear
  /// message instead of scattering files into an unrelated directory.
  static ProjectInfo? locate(String startDirectory) {
    var directory = Directory(startDirectory).absolute;

    while (true) {
      final pubspec = File(p.join(directory.path, 'pubspec.yaml'));
      if (pubspec.existsSync()) {
        final packageName = _readPackageName(pubspec);
        if (packageName != null) {
          return ProjectInfo(root: directory.path, packageName: packageName);
        }
      }

      final parent = directory.parent;
      if (parent.path == directory.path) return null;
      directory = parent;
    }
  }

  static String? _readPackageName(File pubspec) {
    try {
      final match =
          RegExp(r'^name:\s*([A-Za-z_][A-Za-z0-9_]*)\s*$', multiLine: true)
              .firstMatch(pubspec.readAsStringSync());
      return match?.group(1);
    } catch (_) {
      return null;
    }
  }
}
