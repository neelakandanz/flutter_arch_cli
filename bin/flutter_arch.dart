import 'dart:io';

import 'package:flutter_arch_cli/flutter_arch_cli.dart';

/// Entry point for the `flutter-arch` CLI tool.
Future<void> main(List<String> args) async {
  await _flushThenExit(await FlutterArchCommandRunner().run(args));
}

/// Flushes stdout/stderr and exits with the given [status] code.
Future<void> _flushThenExit(int? status) async {
  await Future.wait<void>([stdout.flush(), stderr.flush()]);
  exit(status ?? 0);
}
