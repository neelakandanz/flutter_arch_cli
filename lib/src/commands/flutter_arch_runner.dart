import 'package:args/args.dart';
import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';

import 'add_command.dart';
import 'create_command.dart';

/// The version of the flutter_archx package.
const packageVersion = '2.0.0';

/// The command runner for the `flutter-arch` CLI.
///
/// This is the top-level entry point that registers all available commands
/// and handles global flags like `--version`.
class FlutterArchCommandRunner extends CommandRunner<int> {
  FlutterArchCommandRunner({Logger? logger})
      : _logger = logger ?? Logger(),
        super(
          'flutter-arch',
          '🏗️  Enterprise Flutter Architecture CLI\n'
              '   Scaffold production-ready Flutter projects with clean architecture.',
        ) {
    argParser.addFlag(
      'version',
      abbr: 'v',
      negatable: false,
      help: 'Print the current version.',
    );

    addCommand(CreateCommand(logger: _logger));
    addCommand(AddCommand(logger: _logger));
  }

  final Logger _logger;

  @override
  Future<int> run(Iterable<String> args) async {
    try {
      final topLevelResults = parse(args);
      return await runCommand(topLevelResults) ?? ExitCode.success.code;
    } on FormatException catch (e) {
      _logger
        ..err(e.message)
        ..info('')
        ..info(usage);
      return ExitCode.usage.code;
    } on UsageException catch (e) {
      _logger
        ..err(e.message)
        ..info('')
        ..info(e.usage);
      return ExitCode.usage.code;
    } catch (e) {
      _logger.err('$e');
      return ExitCode.software.code;
    }
  }

  @override
  Future<int?> runCommand(ArgResults topLevelResults) async {
    if (topLevelResults['version'] == true) {
      _logger.info('flutter-arch version $packageVersion');
      return ExitCode.success.code;
    }

    return super.runCommand(topLevelResults);
  }
}
