import 'dart:io';

import '../models/feature.dart';
import '../utils/project_locator.dart';

/// What happened when a route was registered.
class RouteRegistrationResult {
  const RouteRegistrationResult({
    required this.routesUpdated,
    required this.pagesUpdated,
    this.alreadyRegistered = false,
    this.warnings = const [],
    this.manualSnippet,
  });

  final bool routesUpdated;
  final bool pagesUpdated;

  /// True when the route constant was already present and nothing changed.
  final bool alreadyRegistered;

  /// Human-readable problems encountered while patching.
  final List<String> warnings;

  /// Code the user should paste by hand when patching failed.
  final String? manualSnippet;

  bool get isComplete => routesUpdated && pagesUpdated;
}

/// Inserts a new route into an existing project's routing files.
///
/// This is the part of `add feature` that removes real repetition: without it
/// every new screen means hand-editing `app_routes.dart` and `app_pages.dart`.
///
/// All edits are anchor-based and conservative — if an anchor is missing the
/// file is left untouched and the caller is handed a snippet to paste.
class RouteRegistrar {
  const RouteRegistrar({required this.project});

  final ProjectInfo project;

  /// Registers [route], returning what was changed.
  Future<RouteRegistrationResult> register(FeatureRoute route) async {
    final warnings = <String>[];

    final routesFile = File(project.appRoutesPath);
    final pagesFile = File(project.appPagesPath);

    if (!routesFile.existsSync() || !pagesFile.existsSync()) {
      return RouteRegistrationResult(
        routesUpdated: false,
        pagesUpdated: false,
        warnings: const [
          'Could not find lib/app/routes/app_routes.dart and app_pages.dart.',
        ],
        manualSnippet: _manualSnippet(route),
      );
    }

    final routesContent = routesFile.readAsStringSync();
    if (RegExp('String\\s+${RegExp.escape(route.name)}\\s*=')
        .hasMatch(routesContent)) {
      return const RouteRegistrationResult(
        routesUpdated: false,
        pagesUpdated: false,
        alreadyRegistered: true,
      );
    }

    // --- app_routes.dart ---
    var routesUpdated = false;
    final patchedRoutes = _patchAppRoutes(routesContent, route);
    if (patchedRoutes != null) {
      routesFile.writeAsStringSync(patchedRoutes);
      routesUpdated = true;
    } else {
      warnings.add(
        'Could not find the closing brace of AppRoutes in app_routes.dart.',
      );
    }

    // --- app_pages.dart ---
    var pagesUpdated = false;
    final patchedPages = _patchAppPages(pagesFile.readAsStringSync(), route);
    if (patchedPages != null) {
      pagesFile.writeAsStringSync(patchedPages);
      pagesUpdated = true;
    } else {
      warnings.add(
        'Could not find the pages list in app_pages.dart.',
      );
    }

    return RouteRegistrationResult(
      routesUpdated: routesUpdated,
      pagesUpdated: pagesUpdated,
      warnings: warnings,
      manualSnippet: warnings.isEmpty ? null : _manualSnippet(route),
    );
  }

  // ── app_routes.dart ─────────────────────────────────────────────

  /// Inserts the constant just before the class's closing brace.
  static String? _patchAppRoutes(String content, FeatureRoute route) {
    final closing = content.lastIndexOf('}');
    if (closing == -1) return null;

    final declaration =
        "  static const String ${route.name} = '${route.path}';\n";

    // Keep a blank line between the previous member and the new one.
    final before = content.substring(0, closing);
    final needsBlankLine = !before.endsWith('\n\n');

    return '$before${needsBlankLine ? '\n' : ''}$declaration'
        '${content.substring(closing)}';
  }

  // ── app_pages.dart ──────────────────────────────────────────────

  /// Adds the imports and the `GetPage` entry.
  static String? _patchAppPages(String content, FeatureRoute route) {
    final lines = content.split('\n');

    final newImports = <String>[
      "import '../../${route.viewFile}';",
      if (route.bindingFile != null) "import '../../${route.bindingFile}';",
    ].where((line) => !lines.contains(line)).toList();

    final withImports = _insertImports(lines, newImports);
    final withPage = _insertPage(withImports, route);
    if (withPage == null) return null;

    return withPage.join('\n');
  }

  /// Merges [newImports] into the existing relative-import block, keeping it
  /// alphabetically sorted so `directives_ordering` stays happy.
  static List<String> _insertImports(
    List<String> lines,
    List<String> newImports,
  ) {
    if (newImports.isEmpty) return lines;

    final indices = <int>[];
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].startsWith("import '../../")) indices.add(i);
    }

    if (indices.isEmpty) {
      // No relative imports yet — put them after the last import of any kind.
      final lastImport =
          lines.lastIndexWhere((line) => line.startsWith('import '));
      if (lastImport == -1) return [...newImports, ...lines];
      return [
        ...lines.sublist(0, lastImport + 1),
        ...newImports,
        ...lines.sublist(lastImport + 1),
      ];
    }

    final isContiguous = indices.last - indices.first == indices.length - 1;
    if (!isContiguous) {
      // Someone reordered the file; append rather than risk eating a line.
      return [
        ...lines.sublist(0, indices.last + 1),
        ...newImports,
        ...lines.sublist(indices.last + 1),
      ];
    }

    final merged = <String>{
      ...lines.sublist(indices.first, indices.last + 1),
      ...newImports,
    }.toList()
      ..sort();

    return [
      ...lines.sublist(0, indices.first),
      ...merged,
      ...lines.sublist(indices.last + 1),
    ];
  }

  /// Inserts the `GetPage` entry before the closing `];` of the pages list.
  static List<String>? _insertPage(List<String> lines, FeatureRoute route) {
    final closing = lines.lastIndexWhere((line) => line.trim() == '];');
    if (closing == -1) return null;

    return [
      ...lines.sublist(0, closing),
      ..._pageEntry(route).split('\n'),
      ...lines.sublist(closing),
    ];
  }

  static String _pageEntry(FeatureRoute route) {
    final buffer = StringBuffer()
      ..writeln('    GetPage<dynamic>(')
      ..writeln('      name: AppRoutes.${route.name},')
      ..writeln('      page: () => const ${route.view}(),');
    if (route.binding != null) {
      buffer.writeln('      binding: ${route.binding}(),');
    }
    buffer
      ..writeln('      transition: Transition.${route.transition},')
      ..write('    ),');
    return buffer.toString();
  }

  // ── Fallback ────────────────────────────────────────────────────

  static String _manualSnippet(FeatureRoute route) {
    return '''
Add to lib/app/routes/app_routes.dart:

  static const String ${route.name} = '${route.path}';

Add to lib/app/routes/app_pages.dart:

  import '../../${route.viewFile}';
${route.bindingFile == null ? '' : "  import '../../${route.bindingFile}';\n"}
${_pageEntry(route)}''';
  }
}
