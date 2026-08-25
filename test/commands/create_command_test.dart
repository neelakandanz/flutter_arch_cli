import 'package:flutter_arch_cli/src/commands/flutter_arch_runner.dart';
import 'package:test/test.dart';

void main() {
  group('FlutterArchCommandRunner', () {
    late FlutterArchCommandRunner runner;

    setUp(() {
      runner = FlutterArchCommandRunner();
    });

    test('has correct executable name', () {
      expect(runner.executableName, equals('flutter-arch'));
    });

    test('has create command registered', () {
      expect(runner.commands.containsKey('create'), isTrue);
    });

    test('version flag returns success', () async {
      final result = await runner.run(['--version']);
      expect(result, equals(0));
    });

    test('create command without name returns usage error', () async {
      final result = await runner.run(['create']);
      expect(result, equals(64)); // ExitCode.usage
    });
  });
}
