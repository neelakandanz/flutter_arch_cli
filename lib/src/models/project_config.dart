import '../config/catalog.dart';
import 'add_on.dart';
import 'feature.dart';
import 'storage_backend.dart';
import 'theme_palette.dart';

/// The fully resolved answer set for a `create` run.
///
/// Produced either by the interactive wizard or entirely from CLI flags, then
/// handed to `ProjectGenerator`. Feature dependencies are resolved in the
/// constructor, so consumers can trust that [featureIds] is self-consistent.
class ProjectConfig {
  ProjectConfig({
    required this.projectName,
    required this.projectPath,
    required this.org,
    required this.description,
    required Set<String> featureIds,
    required Set<String> addOnIds,
    required this.initGit,
    required this.runPubGet,
    this.palette = ThemePalette.mono,
    this.storage = StorageBackend.fallback,
  })  : featureIds = resolveDependencies(featureIds),
        addOnIds = Set<String>.unmodifiable(addOnIds);

  final String projectName;
  final String projectPath;
  final String org;
  final String description;

  /// Selected feature ids, with all `dependsOn` entries pulled in.
  final Set<String> featureIds;

  /// Selected add-on ids.
  final Set<String> addOnIds;

  final bool initGit;
  final bool runPubGet;

  /// The color scheme written into `app/theme/app_colors.dart`.
  final ThemePalette palette;

  /// The package behind the generated `LocalStorage` wrapper.
  final StorageBackend storage;

  /// Expands [selected] to include every transitive `dependsOn` entry.
  ///
  /// Selecting `register` without `login` would otherwise generate a screen
  /// that links to a route that does not exist.
  static Set<String> resolveDependencies(Set<String> selected) {
    final resolved = <String>{};
    final pending = <String>[...selected];

    while (pending.isNotEmpty) {
      final id = pending.removeLast();
      if (!resolved.add(id)) continue;
      final feature = Catalog.featureById(id);
      if (feature == null) continue;
      pending.addAll(feature.dependsOn);
    }

    return Set<String>.unmodifiable(resolved);
  }

  /// Whether the feature with [id] was selected.
  bool hasFeature(String id) => featureIds.contains(id);

  /// Whether the add-on with [id] was selected.
  bool hasAddOn(String id) => addOnIds.contains(id);

  /// Selected features in catalog order.
  List<Feature> get features =>
      Catalog.features.where((f) => featureIds.contains(f.id)).toList();

  /// Selected add-ons in catalog order.
  List<AddOn> get addOns =>
      Catalog.addOns.where((a) => addOnIds.contains(a.id)).toList();

  /// Every route contributed by the selected features, in catalog order.
  List<FeatureRoute> get routes =>
      features.expand((feature) => feature.routes).toList();

  /// Tab features hosted by the bottom-navigation shell, in tab order.
  ///
  /// Empty unless `main_shell` was selected.
  List<Feature> get tabFeatures {
    if (!hasFeature('main_shell')) return const [];
    final tabs = features.where((f) => f.tab != null).toList()
      ..sort((a, b) => a.tab!.order.compareTo(b.tab!.order));
    return tabs;
  }

  /// The route the app opens on.
  String get initialRoute {
    for (final id in const ['splash', 'onboarding', 'login', 'main_shell']) {
      final route = _firstRouteOf(id);
      if (route != null) return route;
    }
    return routes.isEmpty ? 'home' : routes.first.name;
  }

  /// Where the user lands once authenticated.
  String get homeRoute {
    return _firstRouteOf('main_shell') ??
        _firstRouteOf('home') ??
        (routes.isEmpty ? 'home' : routes.first.name);
  }

  /// Where an unauthenticated user is sent.
  ///
  /// Falls back to [homeRoute] when no auth screens were selected, so
  /// auth-free apps still generate valid navigation.
  String get authRoute => _firstRouteOf('login') ?? homeRoute;

  /// Whether any authentication screen was selected.
  bool get hasAuth => hasFeature('login');

  String? _firstRouteOf(String featureId) {
    if (!hasFeature(featureId)) return null;
    final feature = Catalog.featureById(featureId);
    if (feature == null || feature.routes.isEmpty) return null;
    return feature.routes.first.name;
  }
}
