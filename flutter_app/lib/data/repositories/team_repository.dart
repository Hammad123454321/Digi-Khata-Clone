import '../../core/errors/exceptions.dart';
import '../../core/errors/failures.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/result.dart';
import '../../shared/models/role_model.dart';
import '../../shared/models/team_user_model.dart';

class TeamRepository {
  TeamRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<Result<List<RoleModel>>> getRoles() async {
    try {
      final response = await _apiClient.get('/roles');
      final payload = _extractList(response.data);
      final roles = payload
          .whereType<Map>()
          .map((row) => RoleModel.fromJson(Map<String, dynamic>.from(row)))
          .toList();
      return Result.success(roles);
    } on AppException catch (e) {
      return Result.failure(_mapExceptionToFailure(e));
    } catch (_) {
      return const Result.failure(
        UnknownFailure('Failed to load roles'),
      );
    }
  }

  Future<Result<RoleModel>> createRole({
    required String name,
    required Map<String, String> permissions,
  }) async {
    try {
      final response = await _apiClient.post(
        '/roles',
        data: {
          'name': name.trim(),
          'permissions': permissions,
        },
      );
      return Result.success(
        RoleModel.fromJson(_extractMap(response.data)),
      );
    } on AppException catch (e) {
      return Result.failure(_mapExceptionToFailure(e));
    } catch (_) {
      return const Result.failure(
        UnknownFailure('Failed to create role'),
      );
    }
  }

  Future<Result<List<TeamUserModel>>> getTeamUsers() async {
    try {
      final response = await _apiClient.get('/team/users');
      final payload = _extractList(response.data);
      final users = payload
          .whereType<Map>()
          .map((row) => TeamUserModel.fromJson(Map<String, dynamic>.from(row)))
          .toList();
      return Result.success(users);
    } on AppException catch (e) {
      return Result.failure(_mapExceptionToFailure(e));
    } catch (_) {
      return const Result.failure(
        UnknownFailure('Failed to load team users'),
      );
    }
  }

  Future<Result<void>> createTeamUser({
    required String name,
    required String phone,
    required String roleId,
  }) async {
    try {
      await _apiClient.post(
        '/team/users',
        data: {
          'name': name.trim(),
          'phone': phone.trim(),
          'role_id': roleId,
        },
      );
      return const Result.success(null);
    } on AppException catch (e) {
      return Result.failure(_mapExceptionToFailure(e));
    } catch (_) {
      return const Result.failure(
        UnknownFailure('Failed to add team user'),
      );
    }
  }

  Future<Result<TeamUserModel>> updateTeamUserRole({
    required String membershipId,
    required String roleId,
    bool? isActive,
  }) async {
    try {
      final response = await _apiClient.patch(
        '/team/users/$membershipId',
        data: {
          'role_id': roleId,
          if (isActive != null) 'is_active': isActive,
        },
      );
      return Result.success(
        TeamUserModel.fromJson(_extractMap(response.data)),
      );
    } on AppException catch (e) {
      return Result.failure(_mapExceptionToFailure(e));
    } catch (_) {
      return const Result.failure(
        UnknownFailure('Failed to update team user'),
      );
    }
  }

  Map<String, dynamic> _extractMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const FormatException('Invalid API payload');
  }

  List<dynamic> _extractList(dynamic value) {
    if (value is List) return value;
    final map = _extractMap(value);
    for (final key in const ['data', 'results', 'items']) {
      final item = map[key];
      if (item is List) return item;
    }
    throw const FormatException('Invalid API list payload');
  }

  Failure _mapExceptionToFailure(AppException exception) {
    return switch (exception) {
      NetworkException() => NetworkFailure(exception.message),
      ServerException() => ServerFailure(exception.message),
      TimeoutException() => TimeoutFailure(exception.message),
      ValidationException() => ValidationFailure(
          exception.message,
          exception.errors,
        ),
      AuthenticationException() => AuthenticationFailure(exception.message),
      AuthorizationException() => AuthorizationFailure(exception.message),
      _ => UnknownFailure(exception.message),
    };
  }
}
