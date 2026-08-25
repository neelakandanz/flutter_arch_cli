/// Generates all files for the domain/ layer.
class DomainTemplates {
  const DomainTemplates._();

  static Map<String, String> generate({required String projectName}) {
    return {
      'lib/domain/entities/base_entity.dart': _baseEntity(),
      'lib/domain/repositories/base_repository.dart': _baseRepository(),
      'lib/domain/usecases/base_usecase.dart': _baseUseCase(),
    };
  }

  static String _baseEntity() => '''
/// Base entity class for the domain layer.
///
/// Entities represent core business objects and should contain
/// only business logic — no framework dependencies.
abstract class BaseEntity {
  const BaseEntity();

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is BaseEntity && runtimeType == other.runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}
''';

  static String _baseRepository() => '''
/// Base repository contract (interface) for the domain layer.
///
/// Define abstract methods here that the data layer must implement.
/// This ensures the domain layer has no dependency on the data layer.
///
/// Example:
/// ```dart
/// abstract class UserRepository extends BaseRepository {
///   Future<Either<Failure, User>> getUserById(String id);
///   Future<Either<Failure, List<User>>> getUsers();
/// }
/// ```
abstract class BaseRepository {
  const BaseRepository();
}
''';

  static String _baseUseCase() => '''
/// Base use case contract.
///
/// Each use case should represent a single business action.
/// Implements the callable pattern via [call] method.
///
/// Example:
/// ```dart
/// class GetUserUseCase extends UseCase<User, String> {
///   final UserRepository _repo;
///   GetUserUseCase(this._repo);
///
///   @override
///   Future<User> call(String userId) => _repo.getUserById(userId);
/// }
/// ```
abstract class UseCase<ReturnType, Params> {
  const UseCase();
  Future<ReturnType> call(Params params);
}

/// Use case that takes no parameters.
abstract class UseCaseNoParams<ReturnType> {
  const UseCaseNoParams();
  Future<ReturnType> call();
}

/// Placeholder class for use cases that take no parameters.
class NoParams {
  const NoParams();
}
''';
}
