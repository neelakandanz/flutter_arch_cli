import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Remembered answers from the previous `create` run.
///
/// Stored as JSON in `~/.flutter_archx.json` so repeat users are not retyping
/// the same organization, preset, theme color, and storage backend every
/// day — the wizard offers last run's values as the defaults.
class CliDefaults {
  const CliDefaults({this.org, this.preset, this.color, this.storage});

  final String? org;
  final String? preset;
  final String? color;
  final String? storage;

  static const _fileName = '.flutter_archx.json';

  /// Absolute path to the defaults file, or `null` if no home directory
  /// could be determined.
  static String? get filePath {
    final home = Platform.environment['HOME'] ??
        Platform.environment['USERPROFILE'] ??
        Platform.environment['HOMEPATH'];
    if (home == null || home.isEmpty) return null;
    return p.join(home, _fileName);
  }

  /// Loads remembered defaults, returning empty defaults when the file is
  /// missing or unreadable. Never throws — a corrupt file is not worth
  /// failing a project creation over.
  static CliDefaults load() {
    final path = filePath;
    if (path == null) return const CliDefaults();

    try {
      final file = File(path);
      if (!file.existsSync()) return const CliDefaults();
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is! Map<String, dynamic>) return const CliDefaults();
      return CliDefaults(
        org: decoded['org'] as String?,
        preset: decoded['preset'] as String?,
        color: decoded['color'] as String?,
        storage: decoded['storage'] as String?,
      );
    } catch (_) {
      return const CliDefaults();
    }
  }

  /// Persists these defaults. Failures are ignored — remembering preferences
  /// is a convenience, not a requirement.
  void save() {
    final path = filePath;
    if (path == null) return;

    try {
      File(path).writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert({
          if (org != null) 'org': org,
          if (preset != null) 'preset': preset,
          if (color != null) 'color': color,
          if (storage != null) 'storage': storage,
        }),
      );
    } catch (_) {
      // Ignored on purpose.
    }
  }
}
