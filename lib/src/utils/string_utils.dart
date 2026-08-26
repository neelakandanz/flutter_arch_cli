/// Utility class for string manipulation and validation.
class StringUtils {
  const StringUtils._();

  /// Converts a string to PascalCase.
  ///
  /// Example: `my_project_name` → `MyProjectName`
  static String toPascalCase(String input) {
    if (input.isEmpty) return input;
    return input
        .split(RegExp(r'[_\-\s]+'))
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase() + part.substring(1).toLowerCase())
        .join();
  }

  /// Converts a string to camelCase.
  ///
  /// Example: `my_project_name` → `myProjectName`
  static String toCamelCase(String input) {
    final pascal = toPascalCase(input);
    if (pascal.isEmpty) return pascal;
    return pascal[0].toLowerCase() + pascal.substring(1);
  }

  /// Converts a string to snake_case.
  ///
  /// Example: `MyProjectName` → `my_project_name`
  static String toSnakeCase(String input) {
    if (input.isEmpty) return input;
    return input
        .replaceAllMapped(
          RegExp(r'(?<=[a-z])([A-Z])'),
          (match) => '_${match.group(1)}',
        )
        .replaceAll(RegExp(r'[\s\-]+'), '_')
        .toLowerCase();
  }

  /// Converts a string to a human-readable title.
  ///
  /// Example: `my_project_name` → `My Project Name`
  static String toTitleCase(String input) {
    if (input.isEmpty) return input;
    return input
        .split(RegExp(r'[_\-\s]+'))
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase() + part.substring(1).toLowerCase())
        .join(' ');
  }

  /// Validates whether [name] is a valid Dart package name.
  ///
  /// Must be lowercase, start with a letter, and contain only letters,
  /// digits, and underscores.
  static bool isValidPackageName(String name) {
    return RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(name);
  }

  /// Returns a validation error message for an invalid package name,
  /// or `null` if the name is valid.
  static String? validatePackageName(String name) {
    if (name.isEmpty) {
      return 'Project name cannot be empty.';
    }
    if (name.startsWith('_')) {
      return 'Project name cannot start with an underscore.';
    }
    if (name.startsWith(RegExp(r'[0-9]'))) {
      return 'Project name cannot start with a digit.';
    }
    if (!RegExp(r'^[a-z0-9_]+$').hasMatch(name)) {
      return 'Project name can only contain lowercase letters, digits, and underscores.';
    }
    if (_dartReservedWords.contains(name)) {
      return '"$name" is a reserved Dart keyword and cannot be used as a project name.';
    }
    return null;
  }

  static const _dartReservedWords = <String>{
    'abstract',
    'as',
    'assert',
    'async',
    'await',
    'base',
    'break',
    'case',
    'catch',
    'class',
    'const',
    'continue',
    'covariant',
    'default',
    'deferred',
    'do',
    'dynamic',
    'else',
    'enum',
    'export',
    'extends',
    'extension',
    'external',
    'factory',
    'false',
    'final',
    'finally',
    'for',
    'function',
    'get',
    'hide',
    'if',
    'implements',
    'import',
    'in',
    'interface',
    'is',
    'late',
    'library',
    'mixin',
    'new',
    'null',
    'of',
    'on',
    'operator',
    'part',
    'required',
    'rethrow',
    'return',
    'sealed',
    'set',
    'show',
    'static',
    'super',
    'switch',
    'sync',
    'this',
    'throw',
    'true',
    'try',
    'typedef',
    'var',
    'void',
    'when',
    'while',
    'with',
    'yield',
  };
}
