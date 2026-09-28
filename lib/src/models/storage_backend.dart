/// The package backing the generated `LocalStorage` key-value wrapper.
///
/// Every backend produces the same `LocalStorage` API — synchronous `read`
/// and `hasKey`, asynchronous `write`, `remove`, and `clearAll` — so the rest
/// of the generated code never depends on which one was picked.
enum StorageBackend {
  /// Hive Community Edition. The default: fast, pure Dart, no native setup.
  hiveCe(
    id: 'hive_ce',
    title: 'Hive CE',
    description: 'Fast pure-Dart key-value boxes (default)',
    dependencies: {
      'hive_ce': '^2.20.1',
      'hive_ce_flutter': '^2.3.4',
    },
  ),

  /// Drift over SQLite, with a hand-written schema so no build_runner step
  /// is needed before the project compiles.
  drift(
    id: 'drift',
    title: 'Drift',
    description: 'Typed SQLite ORM, ready for relational tables',
    dependencies: {
      'drift': '^2.35.0',
      'drift_flutter': '^0.3.1',
    },
  ),

  /// Raw SQLite through sqflite.
  sqflite(
    id: 'sqflite',
    title: 'sqflite',
    description: 'Plain SQLite with hand-written SQL',
    dependencies: {
      'sqflite': '^2.4.4',
      'path': '^1.9.1',
    },
  );

  const StorageBackend({
    required this.id,
    required this.title,
    required this.description,
    required this.dependencies,
  });

  /// Stable identifier used by the `--storage` flag.
  final String id;

  /// Human-readable name shown in the wizard.
  final String title;

  /// One-line explanation shown next to the title.
  final String description;

  /// Hosted packages added to `dependencies`, as `{package: constraint}`.
  final Map<String, String> dependencies;

  /// The backend used when none is chosen.
  static const StorageBackend fallback = StorageBackend.hiveCe;

  /// Resolves [input] to a backend, accepting a few common spellings
  /// (`hive`, `hive-ce`, `sqlite`). Returns `null` when unrecognized.
  static StorageBackend? parse(String input) {
    final normalized = input.trim().toLowerCase().replaceAll('-', '_');
    switch (normalized) {
      case 'hive':
      case 'hive_ce':
      case 'hivece':
        return StorageBackend.hiveCe;
      case 'drift':
        return StorageBackend.drift;
      case 'sqflite':
      case 'sqlite':
        return StorageBackend.sqflite;
    }
    return null;
  }

  @override
  String toString() => title;
}
