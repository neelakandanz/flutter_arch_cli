/// An optional cross-cutting capability offered by the `create` wizard.
///
/// Unlike a [Feature], an add-on contributes infrastructure rather than
/// screens: extra pubspec dependencies, services, config files, or tooling.
class AddOn {
  const AddOn({
    required this.id,
    required this.title,
    required this.description,
    this.dependencies = const <String, String>{},
    this.devDependencies = const <String, String>{},
    this.sdkDependencies = const <String>{},
  });

  /// Stable identifier used by presets and CLI flags.
  final String id;

  /// Human-readable name shown in the wizard.
  final String title;

  /// One-line explanation shown next to the title.
  final String description;

  /// Hosted packages added to `dependencies`, as `{package: constraint}`.
  final Map<String, String> dependencies;

  /// Hosted packages added to `dev_dependencies`, as `{package: constraint}`.
  final Map<String, String> devDependencies;

  /// Packages sourced from the Flutter SDK (e.g. `flutter_localizations`).
  final Set<String> sdkDependencies;

  @override
  String toString() => title;
}
