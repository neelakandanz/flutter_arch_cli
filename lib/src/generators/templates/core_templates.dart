import '../../models/storage_backend.dart';
import '../../utils/string_utils.dart';

/// Generates all files for the core/ layer.
class CoreTemplates {
  const CoreTemplates._();

  static Map<String, String> generate({
    required String projectName,
    StorageBackend storage = StorageBackend.fallback,
  }) {
    return {
      ..._constants(projectName),
      ..._enums(),
      ..._errors(),
      ..._exceptions(),
      ..._extensions(),
      ..._helpers(),
      ..._utils(),
      ..._validators(),
      ..._network(projectName),
      ..._storage(storage),
      ..._services(projectName),
    };
  }

  static Map<String, String> _constants(String projectName) => {
        'lib/core/constants/app_constants.dart': '''
/// Application-wide constants.
class AppConstants {
  AppConstants._();

  static const String appName = '${StringUtils.toTitleCase(projectName)}';
  static const int paginationLimit = 20;
  static const int otpLength = 6;
  static const Duration sessionTimeout = Duration(minutes: 30);
  static const Duration cacheExpiry = Duration(hours: 24);
  static const String dateFormat = 'dd/MM/yyyy';
  static const String timeFormat = 'HH:mm';
  static const String dateTimeFormat = 'dd/MM/yyyy HH:mm';
}
''',
      };

  static Map<String, String> _enums() => {
        'lib/core/enums/status_enum.dart': '''
/// Common status enumerations used across the application.
enum LoadingStatus { initial, loading, success, error }

enum UserRole { admin, manager, user, guest }

enum SortOrder { ascending, descending }
''',
      };

  static Map<String, String> _errors() => {
        'lib/core/errors/failures.dart': '''
/// Abstract base class for all application failures.
///
/// Follows Clean Architecture pattern for error handling
/// across domain and data layers.
abstract class Failure {
  const Failure({required this.message, this.code});
  final String message;
  final String? code;

  @override
  String toString() => 'Failure(message: \$message, code: \$code)';
}

class ServerFailure extends Failure {
  const ServerFailure({required super.message, super.code});
}

class CacheFailure extends Failure {
  const CacheFailure({required super.message, super.code});
}

class NetworkFailure extends Failure {
  const NetworkFailure({super.message = 'No internet connection', super.code});
}

class AuthFailure extends Failure {
  const AuthFailure({required super.message, super.code});
}

class ValidationFailure extends Failure {
  const ValidationFailure({required super.message, super.code});
}
''',
      };

  static Map<String, String> _exceptions() => {
        'lib/core/exceptions/app_exception.dart': '''
/// Base exception class for the application.
class AppException implements Exception {
  const AppException({required this.message, this.code, this.stackTrace});
  final String message;
  final String? code;
  final StackTrace? stackTrace;

  @override
  String toString() => 'AppException(message: \$message, code: \$code)';
}

class ServerException extends AppException {
  const ServerException({required super.message, super.code, super.stackTrace});
}

class CacheException extends AppException {
  const CacheException({required super.message, super.code, super.stackTrace});
}

class UnauthorizedException extends AppException {
  const UnauthorizedException({
    super.message = 'Unauthorized access',
    super.code,
    super.stackTrace,
  });
}

class NotFoundException extends AppException {
  const NotFoundException({
    super.message = 'Resource not found',
    super.code,
    super.stackTrace,
  });
}
''',
      };

  static Map<String, String> _extensions() => {
        'lib/core/extensions/string_extensions.dart': '''
/// String utility extensions.
extension StringExtensions on String {
  String get capitalize =>
      isEmpty ? this : '\${this[0].toUpperCase()}\${substring(1)}';

  String get capitalizeWords =>
      split(' ').map((w) => w.capitalize).join(' ');

  bool get isEmail =>
      RegExp(r'^[\\w-\\.]+@([\\w-]+\\.)+[\\w-]{2,4}\$').hasMatch(this);

  bool get isPhone => RegExp(r'^\\+?[0-9]{10,15}\$').hasMatch(this);

  bool get isNumeric => double.tryParse(this) != null;
}
''',
        'lib/core/extensions/context_extensions.dart': '''
import 'package:flutter/material.dart';

/// BuildContext convenience extensions.
extension ContextExtensions on BuildContext {
  ThemeData get theme => Theme.of(this);
  TextTheme get textTheme => Theme.of(this).textTheme;
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  MediaQueryData get mediaQuery => MediaQuery.of(this);
  Size get screenSize => MediaQuery.sizeOf(this);
  double get screenWidth => screenSize.width;
  double get screenHeight => screenSize.height;
  bool get isDarkMode => theme.brightness == Brightness.dark;

  void showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? colorScheme.error : null,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
''',
        'lib/core/extensions/datetime_extensions.dart': '''
import 'package:intl/intl.dart';

/// DateTime utility extensions.
extension DateTimeExtensions on DateTime {
  String format([String pattern = 'dd/MM/yyyy']) => DateFormat(pattern).format(this);
  String get timeAgo {
    final diff = DateTime.now().difference(this);
    if (diff.inDays > 365) return '\${(diff.inDays / 365).floor()}y ago';
    if (diff.inDays > 30) return '\${(diff.inDays / 30).floor()}mo ago';
    if (diff.inDays > 0) return '\${diff.inDays}d ago';
    if (diff.inHours > 0) return '\${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '\${diff.inMinutes}m ago';
    return 'Just now';
  }
  bool get isToday {
    final now = DateTime.now();
    return year == now.year && month == now.month && day == now.day;
  }
}
''',
      };

  static Map<String, String> _helpers() => {
        'lib/core/helpers/date_helper.dart': '''
import 'package:intl/intl.dart';

/// Date formatting and manipulation helpers.
class DateHelper {
  DateHelper._();

  static String formatDate(DateTime date, [String pattern = 'dd/MM/yyyy']) {
    return DateFormat(pattern).format(date);
  }

  static String formatTime(DateTime date, [String pattern = 'HH:mm']) {
    return DateFormat(pattern).format(date);
  }

  static DateTime? tryParse(String dateStr, [String pattern = 'dd/MM/yyyy']) {
    try { return DateFormat(pattern).parse(dateStr); } catch (_) { return null; }
  }
}
''',
      };

  static Map<String, String> _utils() => {
        'lib/core/utils/debouncer.dart': '''
import 'dart:async';

/// Debouncer utility to limit the rate of function execution.
class Debouncer {
  Debouncer({this.duration = const Duration(milliseconds: 500)});
  final Duration duration;
  Timer? _timer;

  void call(void Function() action) {
    _timer?.cancel();
    _timer = Timer(duration, action);
  }

  void dispose() => _timer?.cancel();
}
''',
      };

  static Map<String, String> _validators() => {
        'lib/core/validators/form_validators.dart': '''
/// Common form field validators.
class FormValidators {
  FormValidators._();

  static String? required(String? value, [String field = 'This field']) {
    if (value == null || value.trim().isEmpty) return '\$field is required';
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.isEmpty) return 'Email is required';
    if (!RegExp(r'^[\\w-\\.]+@([\\w-]+\\.)+[\\w-]{2,4}\$').hasMatch(value)) {
      return 'Please enter a valid email';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'Password must be at least 8 characters';
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.isEmpty) return 'Phone number is required';
    if (!RegExp(r'^\\+?[0-9]{10,15}\$').hasMatch(value)) {
      return 'Please enter a valid phone number';
    }
    return null;
  }

  static String? confirmPassword(String? value, String? password) {
    if (value != password) return 'Passwords do not match';
    return null;
  }
}
''',
      };

  static Map<String, String> _network(String projectName) => {
        'lib/core/network/api_client.dart': _apiClient(projectName),
        'lib/core/network/api_endpoints.dart': _apiEndpoints(),
        'lib/core/network/api_interceptor.dart': _apiInterceptor(projectName),
        'lib/core/network/network_info.dart': _networkInfo(),
      };

  static String _apiClient(String projectName) => '''
import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response, FormData, MultipartFile;

import '../../app/config/app_config.dart';
import 'api_interceptor.dart';

/// Centralized HTTP client built on Dio.
///
/// Pre-configured with base URL, timeouts, and interceptors.
class ApiClient extends GetxService {
  late final Dio _dio;

  Dio get dio => _dio;

  @override
  void onInit() {
    super.onInit();
    final config = AppConfig.instance;

    _dio = Dio(
      BaseOptions(
        baseUrl: config.baseUrl,
        connectTimeout: Duration(milliseconds: config.connectTimeout),
        receiveTimeout: Duration(milliseconds: config.receiveTimeout),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _dio.interceptors.addAll([
      ApiInterceptor(),
      if (config.enableLogging) LogInterceptor(
        requestBody: true,
        responseBody: true,
      ),
    ]);
  }

  Future<Response<T>> get<T>(String path, {Map<String, dynamic>? queryParameters}) =>
      _dio.get<T>(path, queryParameters: queryParameters);

  Future<Response<T>> post<T>(String path, {dynamic data}) =>
      _dio.post<T>(path, data: data);

  Future<Response<T>> put<T>(String path, {dynamic data}) =>
      _dio.put<T>(path, data: data);

  Future<Response<T>> patch<T>(String path, {dynamic data}) =>
      _dio.patch<T>(path, data: data);

  Future<Response<T>> delete<T>(String path, {dynamic data}) =>
      _dio.delete<T>(path, data: data);
}
''';

  static String _apiEndpoints() => '''
/// Centralized API endpoint definitions.
class ApiEndpoints {
  ApiEndpoints._();

  // Auth
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String refreshToken = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String forgotPassword = '/auth/forgot-password';

  // Users
  static const String users = '/users';
  static String userById(String id) => '/users/\$id';

  // Employees
  static const String employees = '/employees';
  static String employeeById(String id) => '/employees/\$id';

  // Attendance
  static const String attendance = '/attendance';
  static const String checkIn = '/attendance/check-in';
  static const String checkOut = '/attendance/check-out';

  // Leave
  static const String leaves = '/leaves';
  static String leaveById(String id) => '/leaves/\$id';

  // Payroll
  static const String payroll = '/payroll';

  // Reports
  static const String reports = '/reports';
}
''';

  static String _apiInterceptor(String projectName) => '''
import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response;

import '../storage/secure_storage.dart';
import '../storage/storage_keys.dart';

/// API interceptor for authentication and error handling.
class ApiInterceptor extends Interceptor {
  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final secureStorage = Get.find<SecureStorage>();
    final token = await secureStorage.read(StorageKeys.accessToken);
    if (token != null) {
      options.headers['Authorization'] = 'Bearer \$token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 401) {
      // TODO: Implement token refresh or redirect to login
    }
    handler.next(err);
  }
}
''';

  static String _networkInfo() => '''
import 'package:connectivity_plus/connectivity_plus.dart';

/// Checks network connectivity status.
class NetworkInfo {
  NetworkInfo({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  Future<bool> get isConnected async {
    final results = await _connectivity.checkConnectivity();
    return !results.contains(ConnectivityResult.none);
  }

  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      _connectivity.onConnectivityChanged;
}
''';

  /// The `LocalStorage` wrapper for [storage].
  ///
  /// Every variant exposes the same API — including the synchronous `read`
  /// and `hasKey` that preferences are read with before the first frame — so
  /// nothing else in the generated project changes with the backend. The SQL
  /// backends get that by loading the table into memory once in `init()` and
  /// writing through on every change.
  static String _localStorage(StorageBackend storage) {
    switch (storage) {
      case StorageBackend.hiveCe:
        return '''
import 'package:get/get.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

/// Wrapper around a Hive CE box for non-sensitive local data.
///
/// Call [init] once, before the first read — `bootstrap()` does this.
class LocalStorage extends GetxService {
  static const String _boxName = 'app_storage';

  /// Opens the backing box. Safe to call more than once.
  static Future<void> init() async {
    if (Hive.isBoxOpen(_boxName)) return;
    await Hive.initFlutter();
    await Hive.openBox<dynamic>(_boxName);
  }

  Box<dynamic> get _box => Hive.box<dynamic>(_boxName);

  T? read<T>(String key) => _box.get(key) as T?;
  Future<void> write(String key, dynamic value) => _box.put(key, value);
  Future<void> remove(String key) => _box.delete(key);
  Future<void> clearAll() async => _box.clear();
  bool hasKey(String key) => _box.containsKey(key);
}
''';
      case StorageBackend.drift:
        return '''
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:get/get.dart';

/// Wrapper around a Drift (SQLite) key-value table for non-sensitive local
/// data.
///
/// Values are JSON-encoded. The table is loaded into memory by [init], so
/// reads stay synchronous; writes update memory first, then the database.
/// Call [init] once, before the first read — `bootstrap()` does this.
class LocalStorage extends GetxService {
  static _KeyValueDatabase? _db;
  static final Map<String, dynamic> _cache = <String, dynamic>{};

  /// Opens the database and loads every stored value. Safe to call more
  /// than once.
  static Future<void> init() async {
    if (_db != null) return;
    final db = _KeyValueDatabase();
    final rows = await db
        .customSelect('SELECT key, value FROM \${_KeyValueDatabase.table}')
        .get();
    for (final row in rows) {
      _cache[row.read<String>('key')] = jsonDecode(row.read<String>('value'));
    }
    _db = db;
  }

  /// The underlying database, for adding your own tables and queries.
  static GeneratedDatabase get database => _requireDb();

  static _KeyValueDatabase _requireDb() {
    final db = _db;
    if (db == null) {
      throw StateError('LocalStorage.init() must be awaited before use.');
    }
    return db;
  }

  T? read<T>(String key) => _cache[key] as T?;

  Future<void> write(String key, dynamic value) {
    _cache[key] = value;
    return _requireDb().customStatement(
      'INSERT OR REPLACE INTO \${_KeyValueDatabase.table} (key, value) '
      'VALUES (?, ?)',
      [key, jsonEncode(value)],
    );
  }

  Future<void> remove(String key) {
    _cache.remove(key);
    return _requireDb().customStatement(
      'DELETE FROM \${_KeyValueDatabase.table} WHERE key = ?',
      [key],
    );
  }

  Future<void> clearAll() {
    _cache.clear();
    return _requireDb()
        .customStatement('DELETE FROM \${_KeyValueDatabase.table}');
  }

  bool hasKey(String key) => _cache.containsKey(key);
}

/// A schema written by hand, so the project compiles without a
/// `build_runner` step. Add generated Drift tables alongside it once you run
/// code generation.
class _KeyValueDatabase extends GeneratedDatabase {
  _KeyValueDatabase() : super(driftDatabase(name: 'app_storage'));

  static const String table = 'key_value';

  @override
  int get schemaVersion => 1;

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  Iterable<DatabaseSchemaEntity> get allSchemaEntities => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => customStatement(
          'CREATE TABLE IF NOT EXISTS \$table '
          '(key TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL)',
        ),
      );
}
''';
      case StorageBackend.sqflite:
        return '''
import 'dart:convert';

import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Wrapper around a sqflite key-value table for non-sensitive local data.
///
/// Values are JSON-encoded. The table is loaded into memory by [init], so
/// reads stay synchronous; writes update memory first, then the database.
/// Call [init] once, before the first read — `bootstrap()` does this.
class LocalStorage extends GetxService {
  static const String _table = 'key_value';
  static Database? _db;
  static final Map<String, dynamic> _cache = <String, dynamic>{};

  /// Opens the database and loads every stored value. Safe to call more
  /// than once.
  static Future<void> init() async {
    if (_db != null) return;
    final db = await openDatabase(
      p.join(await getDatabasesPath(), 'app_storage.db'),
      version: 1,
      onCreate: (db, version) => db.execute(
        'CREATE TABLE \$_table '
        '(key TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL)',
      ),
    );
    for (final row in await db.query(_table)) {
      _cache[row['key']! as String] = jsonDecode(row['value']! as String);
    }
    _db = db;
  }

  /// The underlying database, for adding your own tables and queries.
  static Database get database => _requireDb();

  static Database _requireDb() {
    final db = _db;
    if (db == null) {
      throw StateError('LocalStorage.init() must be awaited before use.');
    }
    return db;
  }

  T? read<T>(String key) => _cache[key] as T?;

  Future<void> write(String key, dynamic value) async {
    _cache[key] = value;
    await _requireDb().insert(
      _table,
      {'key': key, 'value': jsonEncode(value)},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> remove(String key) async {
    _cache.remove(key);
    await _requireDb().delete(_table, where: 'key = ?', whereArgs: [key]);
  }

  Future<void> clearAll() async {
    _cache.clear();
    await _requireDb().delete(_table);
  }

  bool hasKey(String key) => _cache.containsKey(key);
}
''';
    }
  }

  static Map<String, String> _storage(StorageBackend storage) => {
        'lib/core/storage/secure_storage.dart': '''
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';

/// Wrapper around FlutterSecureStorage for sensitive data.
class SecureStorage extends GetxService {
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> write(String key, String value) => _storage.write(key: key, value: value);
  Future<String?> read(String key) => _storage.read(key: key);
  Future<void> remove(String key) => _storage.delete(key: key);
  Future<void> clearAll() => _storage.deleteAll();
  Future<bool> containsKey(String key) => _storage.containsKey(key: key);
}
''',
        'lib/core/storage/local_storage.dart': _localStorage(storage),
        'lib/core/storage/storage_keys.dart': '''
/// Storage key constants for local and secure storage.
class StorageKeys {
  StorageKeys._();

  // Auth
  static const String accessToken = 'access_token';
  static const String refreshToken = 'refresh_token';
  static const String userId = 'user_id';

  // Settings
  static const String themeMode = 'theme_mode';
  static const String locale = 'locale';
  static const String isFirstLaunch = 'is_first_launch';
  static const String isLoggedIn = 'is_logged_in';
  static const String pushNotifications = 'push_notifications';
}
''',
      };

  static Map<String, String> _services(String projectName) => {
        'lib/core/services/auth_service.dart': '''
import 'package:get/get.dart';

import '../storage/secure_storage.dart';
import '../storage/storage_keys.dart';

/// Manages authentication state and token lifecycle.
class AuthService extends GetxService {
  final _isAuthenticated = false.obs;
  bool get isAuthenticated => _isAuthenticated.value;

  Future<void> saveTokens({required String accessToken, String? refreshToken}) async {
    final storage = Get.find<SecureStorage>();
    await storage.write(StorageKeys.accessToken, accessToken);
    if (refreshToken != null) {
      await storage.write(StorageKeys.refreshToken, refreshToken);
    }
    _isAuthenticated.value = true;
  }

  Future<void> clearSession() async {
    final storage = Get.find<SecureStorage>();
    await storage.remove(StorageKeys.accessToken);
    await storage.remove(StorageKeys.refreshToken);
    _isAuthenticated.value = false;
  }

  Future<bool> checkAuthStatus() async {
    final storage = Get.find<SecureStorage>();
    final token = await storage.read(StorageKeys.accessToken);
    _isAuthenticated.value = token != null;
    return _isAuthenticated.value;
  }
}
''',
        'lib/core/services/logging_service.dart': '''
import 'package:get/get.dart';
import 'package:logger/logger.dart' as log;

/// Application logging service.
class LoggingService extends GetxService {
  static late final log.Logger _logger;

  static void init() {
    _logger = log.Logger(printer: log.PrettyPrinter(methodCount: 2));
  }

  static void debug(String message) => _logger.d(message);
  static void info(String message) => _logger.i(message);
  static void warning(String message) => _logger.w(message);
  static void error(String message, [dynamic error, StackTrace? stackTrace]) =>
      _logger.e(message, error: error, stackTrace: stackTrace);
}
''',
        'lib/core/services/notification_service.dart': '''
import 'package:get/get.dart';

/// Push notification handler service.
///
/// TODO: Integrate with firebase_messaging or your preferred
/// push notification provider.
class NotificationService extends GetxService {
  Future<void> initialize() async {
    // TODO: Initialize notification channels and permissions
  }

  Future<String?> getDeviceToken() async {
    // TODO: Return FCM/APNs device token
    return null;
  }

  void handleForegroundMessage(dynamic message) {
    // TODO: Handle foreground notification
  }
}
''',
      };
}
