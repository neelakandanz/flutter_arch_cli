import 'package:flutter_arch_cli/src/utils/string_utils.dart';
import 'package:test/test.dart';

void main() {
  group('StringUtils', () {
    group('toPascalCase', () {
      test('converts snake_case', () {
        expect(StringUtils.toPascalCase('my_project'), equals('MyProject'));
      });

      test('converts kebab-case', () {
        expect(StringUtils.toPascalCase('my-project'), equals('MyProject'));
      });

      test('handles single word', () {
        expect(StringUtils.toPascalCase('project'), equals('Project'));
      });

      test('handles empty string', () {
        expect(StringUtils.toPascalCase(''), equals(''));
      });
    });

    group('toCamelCase', () {
      test('converts snake_case', () {
        expect(StringUtils.toCamelCase('my_project'), equals('myProject'));
      });

      test('handles single word', () {
        expect(StringUtils.toCamelCase('project'), equals('project'));
      });
    });

    group('toSnakeCase', () {
      test('converts PascalCase', () {
        expect(StringUtils.toSnakeCase('MyProject'), equals('my_project'));
      });

      test('handles already snake_case', () {
        expect(StringUtils.toSnakeCase('my_project'), equals('my_project'));
      });
    });

    group('toTitleCase', () {
      test('converts snake_case', () {
        expect(StringUtils.toTitleCase('my_project'), equals('My Project'));
      });
    });

    group('isValidPackageName', () {
      test('valid names', () {
        expect(StringUtils.isValidPackageName('my_app'), isTrue);
        expect(StringUtils.isValidPackageName('app123'), isTrue);
        expect(StringUtils.isValidPackageName('a'), isTrue);
      });

      test('invalid names', () {
        expect(StringUtils.isValidPackageName('MyApp'), isFalse);
        expect(StringUtils.isValidPackageName('123app'), isFalse);
        expect(StringUtils.isValidPackageName('my-app'), isFalse);
        expect(StringUtils.isValidPackageName(''), isFalse);
      });
    });

    group('validatePackageName', () {
      test('returns null for valid names', () {
        expect(StringUtils.validatePackageName('my_app'), isNull);
      });

      test('returns error for empty name', () {
        expect(StringUtils.validatePackageName(''), isNotNull);
      });

      test('returns error for reserved words', () {
        expect(StringUtils.validatePackageName('class'), isNotNull);
        expect(StringUtils.validatePackageName('void'), isNotNull);
      });

      test('returns error for names starting with digit', () {
        expect(StringUtils.validatePackageName('1app'), isNotNull);
      });

      test('returns error for names starting with underscore', () {
        expect(StringUtils.validatePackageName('_app'), isNotNull);
      });
    });
  });
}
