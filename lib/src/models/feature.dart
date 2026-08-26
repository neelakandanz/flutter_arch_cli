/// A single navigable route contributed by a [Feature].
///
/// Route definitions are collected from every selected feature and used to
/// generate `app/routes/app_routes.dart` and `app/routes/app_pages.dart`,
/// so a project only ever contains routes for the screens it actually has.
class FeatureRoute {
  const FeatureRoute({
    required this.name,
    required this.path,
    required this.view,
    required this.viewFile,
    this.binding,
    this.bindingFile,
    this.transition = 'fadeIn',
  });

  /// Dart identifier used for the constant in `AppRoutes` (e.g. `login`).
  final String name;

  /// The URL-style route path (e.g. `/login`).
  final String path;

  /// The view widget class name (e.g. `LoginView`).
  final String view;

  /// Path to the view file, relative to `lib/`.
  final String viewFile;

  /// The GetX binding class name, if the route has one.
  final String? binding;

  /// Path to the binding file, relative to `lib/`.
  final String? bindingFile;

  /// The `Transition` enum value used when navigating to this route.
  final String transition;

  /// Returns a copy with the given fields replaced.
  FeatureRoute copyWith({String? path, String? transition}) {
    return FeatureRoute(
      name: name,
      path: path ?? this.path,
      view: view,
      viewFile: viewFile,
      binding: binding,
      bindingFile: bindingFile,
      transition: transition ?? this.transition,
    );
  }
}

/// Metadata describing how a feature appears as a tab inside the
/// bottom-navigation shell.
class FeatureTab {
  const FeatureTab({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.view,
    required this.viewFile,
    required this.controller,
    required this.controllerFile,
    required this.order,
  });

  /// Label rendered under the navigation destination.
  final String label;

  /// Unselected icon (e.g. `Icons.home_outlined`).
  final String icon;

  /// Selected icon (e.g. `Icons.home`).
  final String selectedIcon;

  /// The view widget class shown when the tab is active.
  final String view;

  /// Path to the view file, relative to `lib/`.
  final String viewFile;

  /// The controller registered by the shell binding for this tab.
  final String controller;

  /// Path to the controller file, relative to `lib/`.
  final String controllerFile;

  /// Sort order of the tab within the navigation bar.
  final int order;
}

/// A selectable screen module offered by the `create` wizard.
class Feature {
  const Feature({
    required this.id,
    required this.title,
    required this.description,
    required this.group,
    this.dependsOn = const <String>{},
    this.routes = const <FeatureRoute>[],
    this.tab,
  });

  /// Stable identifier used by presets, CLI flags, and dependency resolution.
  final String id;

  /// Human-readable name shown in the wizard.
  final String title;

  /// One-line explanation shown next to the title.
  final String description;

  /// Wizard grouping heading (e.g. `Authentication`).
  final String group;

  /// Ids of features that must also be selected for this one to work.
  final Set<String> dependsOn;

  /// Routes this feature registers.
  final List<FeatureRoute> routes;

  /// Bottom-navigation metadata, when the feature can be hosted as a tab.
  final FeatureTab? tab;

  @override
  String toString() => title;
}
