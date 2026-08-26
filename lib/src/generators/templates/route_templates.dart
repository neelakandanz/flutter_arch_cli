import '../../models/project_config.dart';

/// Generates the routing layer from the selected features.
///
/// Both files are derived entirely from [ProjectConfig.routes], so a project
/// never contains a route constant or `GetPage` for a screen it does not have.
class RouteTemplates {
  const RouteTemplates._();

  static Map<String, String> generate({required ProjectConfig config}) {
    return {
      'lib/app/routes/app_routes.dart': _appRoutes(config),
      'lib/app/routes/app_pages.dart': _appPages(config),
    };
  }

  static String _appRoutes(ProjectConfig config) {
    final buffer = StringBuffer()
      ..writeln('/// Centralized route path constants.')
      ..writeln('///')
      ..writeln('/// Generated from the features selected at project '
          'creation time.')
      ..writeln('/// Add a constant here for each new screen, and register '
          'the matching')
      ..writeln('/// page in `app_pages.dart`.')
      ..writeln('abstract class AppRoutes {')
      ..writeln('  AppRoutes._();');

    var currentGroup = '';
    for (final feature in config.features) {
      if (feature.routes.isEmpty) continue;
      if (feature.group != currentGroup) {
        currentGroup = feature.group;
        buffer
          ..writeln()
          ..writeln('  // --- $currentGroup ---');
      }
      for (final route in feature.routes) {
        buffer.writeln(
          "  static const String ${route.name} = '${route.path}';",
        );
      }
    }

    buffer.writeln('}');
    return buffer.toString();
  }

  static String _appPages(ProjectConfig config) {
    final imports = <String>{};
    for (final route in config.routes) {
      imports.add('../../${route.viewFile}');
      if (route.bindingFile != null) {
        imports.add('../../${route.bindingFile}');
      }
    }

    final sortedImports = imports.toList()..sort();

    final buffer = StringBuffer()
      ..writeln("import 'package:get/get.dart';")
      ..writeln();
    for (final import in sortedImports) {
      buffer.writeln("import '$import';");
    }
    buffer
      ..writeln("import 'app_routes.dart';")
      ..writeln()
      ..writeln('/// Application page/route definitions.')
      ..writeln('///')
      ..writeln('/// Maps each route path to its view and binding.')
      ..writeln('class AppPages {')
      ..writeln('  AppPages._();')
      ..writeln()
      ..writeln('  /// The route the application opens on.')
      ..writeln('  static const String initial = AppRoutes.'
          '${config.initialRoute};')
      ..writeln()
      ..writeln('  static final List<GetPage<dynamic>> pages = [');

    var currentGroup = '';
    for (final feature in config.features) {
      if (feature.routes.isEmpty) continue;
      if (feature.group != currentGroup) {
        currentGroup = feature.group;
        buffer.writeln('    // --- $currentGroup ---');
      }
      for (final route in feature.routes) {
        buffer
          ..writeln('    GetPage<dynamic>(')
          ..writeln('      name: AppRoutes.${route.name},')
          ..writeln('      page: () => const ${route.view}(),');
        if (route.binding != null) {
          buffer.writeln('      binding: ${route.binding}(),');
        }
        buffer
          ..writeln('      transition: Transition.${route.transition},')
          ..writeln('    ),');
      }
    }

    buffer
      ..writeln('  ];')
      ..writeln('}');
    return buffer.toString();
  }
}
