import 'dart:io';

import 'package:path/path.dart' as p;

/// Utility class for file and directory operations.
class FileUtils {
  const FileUtils._();

  /// Creates a file at [filePath] with the given [content].
  ///
  /// Parent directories are created recursively if they don't exist.
  static Future<void> createFile(String filePath, String content) async {
    final file = File(filePath);
    await file.parent.create(recursive: true);
    await file.writeAsString(content);
  }

  /// Creates a directory at [dirPath] recursively.
  static Future<void> createDirectory(String dirPath) async {
    final dir = Directory(dirPath);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
  }

  /// Creates multiple files from a map of {relativePath: content}.
  ///
  /// All paths are resolved relative to [basePath].
  static Future<int> createFilesFromMap(
    String basePath,
    Map<String, String> files,
  ) async {
    var count = 0;
    for (final entry in files.entries) {
      final filePath = p.join(basePath, entry.key);
      await createFile(filePath, entry.value);
      count++;
    }
    return count;
  }

  /// Deletes a file if it exists.
  static Future<void> deleteFileIfExists(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Checks if a directory exists at [dirPath].
  static Future<bool> directoryExists(String dirPath) async {
    return Directory(dirPath).exists();
  }
}
