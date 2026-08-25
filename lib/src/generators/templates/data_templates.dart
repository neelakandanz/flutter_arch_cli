/// Generates all files for the data/ layer.
class DataTemplates {
  const DataTemplates._();

  static Map<String, String> generate({required String projectName}) {
    return {
      'lib/data/models/base_model.dart': _baseModel(),
      'lib/data/models/api_response_model.dart': _apiResponseModel(),
      'lib/data/datasources/remote/base_remote_datasource.dart': _baseRemote(),
      'lib/data/datasources/local/base_local_datasource.dart': _baseLocal(),
      'lib/data/repositories/base_repository_impl.dart': _baseRepoImpl(),
    };
  }

  static String _baseModel() => '''
/// Base model class with JSON serialization contract.
///
/// All data models should extend this class and implement
/// [fromJson] factory and [toJson] method.
abstract class BaseModel {
  const BaseModel();

  Map<String, dynamic> toJson();

  @override
  String toString() => toJson().toString();
}
''';

  static String _apiResponseModel() => '''
import 'base_model.dart';

/// Generic API response wrapper model.
class ApiResponseModel<T> extends BaseModel {
  const ApiResponseModel({
    required this.success,
    this.data,
    this.message,
    this.statusCode,
    this.errors,
  });

  final bool success;
  final T? data;
  final String? message;
  final int? statusCode;
  final List<String>? errors;

  factory ApiResponseModel.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic)? fromJsonT,
  ) {
    return ApiResponseModel<T>(
      success: json['success'] as bool? ?? false,
      data: json['data'] != null && fromJsonT != null
          ? fromJsonT(json['data'])
          : json['data'] as T?,
      message: json['message'] as String?,
      statusCode: json['statusCode'] as int?,
      errors: (json['errors'] as List<dynamic>?)?.cast<String>(),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'success': success,
    'data': data,
    'message': message,
    'statusCode': statusCode,
    'errors': errors,
  };
}
''';

  static String _baseRemote() => '''
import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response;

import '../../../core/network/api_client.dart';

/// Base class for remote data sources.
///
/// Provides access to the [ApiClient] and common HTTP methods.
abstract class BaseRemoteDataSource {
  final ApiClient _apiClient = Get.find<ApiClient>();

  Dio get dio => _apiClient.dio;

  /// Override to define the base path for this data source.
  String get basePath;

  Future<Response<T>> get<T>(String path, {Map<String, dynamic>? query}) =>
      _apiClient.get<T>('\$basePath\$path', queryParameters: query);

  Future<Response<T>> post<T>(String path, {dynamic data}) =>
      _apiClient.post<T>('\$basePath\$path', data: data);

  Future<Response<T>> put<T>(String path, {dynamic data}) =>
      _apiClient.put<T>('\$basePath\$path', data: data);

  Future<Response<T>> delete<T>(String path) =>
      _apiClient.delete<T>('\$basePath\$path');
}
''';

  static String _baseLocal() => '''
import 'package:get/get.dart';

import '../../../core/storage/local_storage.dart';

/// Base class for local data sources.
///
/// Provides access to [LocalStorage] for caching and offline data.
abstract class BaseLocalDataSource {
  final LocalStorage _storage = Get.find<LocalStorage>();

  LocalStorage get storage => _storage;

  /// Override to define a storage key prefix for this data source.
  String get keyPrefix;

  Future<void> cache(String key, dynamic data) =>
      _storage.write('\$keyPrefix\$key', data);

  T? getCached<T>(String key) => _storage.read<T>('\$keyPrefix\$key');

  Future<void> clearCache(String key) => _storage.remove('\$keyPrefix\$key');
}
''';

  static String _baseRepoImpl() => '''
/// Base repository implementation.
///
/// Concrete repositories should extend this class and inject
/// their specific remote and local data sources.
///
/// Example:
/// ```dart
/// class UserRepositoryImpl extends BaseRepositoryImpl
///     implements UserRepository {
///   final UserRemoteDataSource _remote;
///   final UserLocalDataSource _local;
///   ...
/// }
/// ```
abstract class BaseRepositoryImpl {
  const BaseRepositoryImpl();
}
''';
}
