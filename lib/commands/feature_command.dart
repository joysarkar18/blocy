// File: lib/commands/feature_command.dart
import 'dart:io';
import 'package:args/command_runner.dart';
import 'package:path/path.dart' as path;
import 'package:ansicolor/ansicolor.dart';

class FeatureCommand extends Command {
  @override
  final name = 'feature';

  @override
  final description = 'Create a new feature with Clean Architecture structure';

  FeatureCommand() {
    argParser.addOption(
      'project-dir',
      abbr: 'p',
      help: 'Path to the Flutter project',
      defaultsTo: '.',
    );
  }

  @override
  Future<void> run() async {
    if (argResults?.rest.isEmpty ?? true) {
      printError('Please provide a feature name.');
      exit(1);
    }

    final featureName = argResults!.rest[0];
    final projectDir = argResults?['project-dir'] as String;

    // Check if it's a Flutter project
    final pubspecFile = File(path.join(projectDir, 'pubspec.yaml'));
    if (!pubspecFile.existsSync()) {
      printError('Cannot find pubspec.yaml. Are you in a Flutter project?');
      exit(1);
    }

    // Create feature folder structure and files
    createFeatureFolders(featureName, projectDir);

    try {
      final snakeCaseName = toSnakeCase(featureName);
      final classNamePrefix = toPascalCase(featureName);

      // Add routes
      final pathRoute = '/$snakeCaseName';
      addRouteToAppRoutes(featureName, pathRoute, projectDir);

      final className = '${classNamePrefix}Page';
      addRouteToAppPages(featureName, className, projectDir);

      // Add to DI container
      addFeatureToInjectionContainer(featureName, projectDir);

      printSuccess('✅ Feature $featureName has been added successfully.');
    } catch (e) {
      printWarning('Configuration files not updated: $e');
      printWarning('You may need to add routes/DI manually.');
    }
  }

  /// Converts a string to snake_case
  String toSnakeCase(String input) {
    return input
        .replaceAll('-', '_')
        .replaceAll(' ', '_')
        .replaceAllMapped(RegExp(r'([A-Z])'),
            (Match match) => '_${match.group(1)!.toLowerCase()}')
        .replaceAll(RegExp(r'_+'), '_')
        .toLowerCase()
        .replaceFirst(RegExp(r'^_'), '')
        .replaceFirst(RegExp(r'_$'), '');
  }

  /// Converts a string to PascalCase
  String toPascalCase(String input) {
    if (input.isEmpty) return '';
    final snake = toSnakeCase(input);
    return snake
        .split('_')
        .where((segment) => segment.isNotEmpty)
        .map((segment) =>
            segment[0].toUpperCase() + segment.substring(1).toLowerCase())
        .join('');
  }

  /// Converts a string to camelCase
  String toCamelCase(String input) {
    final pascal = toPascalCase(input);
    if (pascal.isEmpty) return '';
    return pascal[0].toLowerCase() + pascal.substring(1);
  }

  /// Ensures that lib/core/usecase/usecase.dart exists in the project
  void ensureCoreUsecaseExists(String projectDir) {
    final coreUsecaseDir = path.join(projectDir, 'lib/core/usecase');
    final usecaseFile = File(path.join(coreUsecaseDir, 'usecase.dart'));
    if (!usecaseFile.existsSync()) {
      Directory(coreUsecaseDir).createSync(recursive: true);
      usecaseFile.writeAsStringSync('''
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../error/failures.dart';

abstract class UseCase<T, Params> {
  Future<Either<Failure, T>> call(Params params);
}

class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => [];
}
''');
      print('Created core usecase interface: usecase.dart');
    }
  }

  /// Ensures that lib/core/network and lib/core/error exist with ApiClient and error handling
  void ensureCoreNetworkExists(String projectDir) {
    final networkDir = path.join(projectDir, 'lib/core/network');
    final errorDir = path.join(projectDir, 'lib/core/error');
    Directory(networkDir).createSync(recursive: true);
    Directory(errorDir).createSync(recursive: true);

    final exceptionsFile = File(path.join(errorDir, 'exceptions.dart'));
    if (!exceptionsFile.existsSync()) {
      exceptionsFile.writeAsStringSync('''
class AppException implements Exception {
  final String message;
  final int? statusCode;

  const AppException({required this.message, this.statusCode});

  @override
  String toString() => 'AppException: \$message (statusCode: \$statusCode)';
}

class ServerException extends AppException {
  const ServerException({required super.message, super.statusCode});
}

class NetworkException extends AppException {
  const NetworkException({required super.message, super.statusCode});
}

class CacheException extends AppException {
  const CacheException({required super.message, super.statusCode});
}

class AuthException extends AppException {
  const AuthException({required super.message, super.statusCode});
}

class ValidationException extends AppException {
  final Map<String, dynamic>? errors;

  const ValidationException({
    required super.message,
    super.statusCode = 422,
    this.errors,
  });
}
''');
    }

    final apiExceptionsFile =
        File(path.join(networkDir, 'api_exceptions.dart'));
    if (!apiExceptionsFile.existsSync()) {
      apiExceptionsFile.writeAsStringSync('''
import 'package:dio/dio.dart';
import '../error/exceptions.dart';

class NetworkExceptions {
  static AppException fromDioError(DioException dioError) {
    switch (dioError.type) {
      case DioExceptionType.connectionTimeout:
        return const NetworkException(message: 'Connection timeout with server');
      case DioExceptionType.sendTimeout:
        return const NetworkException(message: 'Send timeout with server');
      case DioExceptionType.receiveTimeout:
        return const NetworkException(message: 'Receive timeout in connection with server');
      case DioExceptionType.badCertificate:
        return const NetworkException(message: 'Bad certificate from server');
      case DioExceptionType.badResponse:
        return _handleBadResponse(dioError.response);
      case DioExceptionType.cancel:
        return const AppException(message: 'Request to server was cancelled');
      case DioExceptionType.connectionError:
        return const NetworkException(message: 'No internet connection. Please check your network.');
      case DioExceptionType.unknown:
      default:
        return AppException(
          message: dioError.message ?? 'Unexpected error occurred',
        );
    }
  }

  static AppException _handleBadResponse(Response? response) {
    final statusCode = response?.statusCode;
    final data = response?.data;

    String message = 'Received invalid status code: \$statusCode';
    Map<String, dynamic>? errors;

    if (data is Map<String, dynamic>) {
      if (data.containsKey('message') && data['message'] is String) {
        message = data['message'];
      } else if (data.containsKey('error') && data['error'] is String) {
        message = data['error'];
      }
      if (data.containsKey('errors') && data['errors'] is Map<String, dynamic>) {
        errors = data['errors'];
      }
    }

    switch (statusCode) {
      case 400:
        return ServerException(message: message, statusCode: statusCode);
      case 401:
      case 403:
        return AuthException(message: message, statusCode: statusCode);
      case 404:
        return ServerException(message: 'Resource not found: \$message', statusCode: statusCode);
      case 422:
        return ValidationException(message: message, statusCode: statusCode, errors: errors);
      case 500:
      case 502:
      case 503:
        return ServerException(message: 'Internal server error: \$message', statusCode: statusCode);
      default:
        return ServerException(message: message, statusCode: statusCode);
    }
  }
}
''');
    }

    final loggingInterceptorFile =
        File(path.join(networkDir, 'logging_interceptor.dart'));
    if (!loggingInterceptorFile.existsSync()) {
      loggingInterceptorFile.writeAsStringSync('''
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:dio/dio.dart';

class LoggingInterceptor extends Interceptor {
  final bool request;
  final bool requestHeader;
  final bool requestBody;
  final bool responseHeader;
  final bool responseBody;
  final bool error;

  LoggingInterceptor({
    this.request = true,
    this.requestHeader = true,
    this.requestBody = true,
    this.responseHeader = false,
    this.responseBody = true,
    this.error = true,
  });

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (request) {
      final buffer = StringBuffer();
      buffer.writeln('┌──────────────────────────────────────────────────────────');
      buffer.writeln('│ 🚀 [DIO REQUEST] ➜ \${options.method.toUpperCase()} \${options.uri}');
      if (requestHeader && options.headers.isNotEmpty) {
        buffer.writeln('├─ Headers:');
        options.headers.forEach((key, value) {
          buffer.writeln('│  • \$key: \$value');
        });
      }
      if (options.queryParameters.isNotEmpty) {
        buffer.writeln('├─ Query Parameters:');
        options.queryParameters.forEach((key, value) {
          buffer.writeln('│  • \$key: \$value');
        });
      }
      if (requestBody && options.data != null) {
        buffer.writeln('├─ Body:');
        buffer.writeln('│  \${_prettyJson(options.data)}');
      }
      buffer.writeln('└──────────────────────────────────────────────────────────');
      _log(buffer.toString());
    }
    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (responseBody) {
      final buffer = StringBuffer();
      final statusCode = response.statusCode ?? 0;
      final statusEmoji = statusCode >= 200 && statusCode < 300 ? '✅' : '⚠️';
      buffer.writeln('┌──────────────────────────────────────────────────────────');
      buffer.writeln('│ \$statusEmoji [DIO RESPONSE] ➜ \${response.requestOptions.method} \${response.requestOptions.uri}');
      buffer.writeln('│ Status: \$statusCode \${response.statusMessage ?? ''}');
      if (responseHeader && response.headers.map.isNotEmpty) {
        buffer.writeln('├─ Headers:');
        response.headers.map.forEach((key, value) {
          buffer.writeln('│  • \$key: \${value.join(', ')}');
        });
      }
      if (response.data != null) {
        buffer.writeln('├─ Response Data:');
        buffer.writeln('│  \${_prettyJson(response.data)}');
      }
      buffer.writeln('└──────────────────────────────────────────────────────────');
      _log(buffer.toString());
    }
    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (error) {
      final buffer = StringBuffer();
      buffer.writeln('┌──────────────────────────────────────────────────────────');
      buffer.writeln('│ 💥 [DIO ERROR] ➜ \${err.requestOptions.method} \${err.requestOptions.uri}');
      buffer.writeln('│ Type: \${err.type}');
      buffer.writeln('│ Message: \${err.message}');
      if (err.response != null) {
        buffer.writeln('│ Status: \${err.response?.statusCode} \${err.response?.statusMessage ?? ''}');
        if (err.response?.data != null) {
          buffer.writeln('├─ Error Data:');
          buffer.writeln('│  \${_prettyJson(err.response?.data)}');
        }
      }
      buffer.writeln('└──────────────────────────────────────────────────────────');
      _log(buffer.toString());
    }
    super.onError(err, handler);
  }

  String _prettyJson(dynamic data) {
    try {
      if (data is Map || data is List) {
        const encoder = JsonEncoder.withIndent('  ');
        return encoder.convert(data).replaceAll('\\n', '\\n│  ');
      } else if (data is String) {
        try {
          final decoded = jsonDecode(data);
          const encoder = JsonEncoder.withIndent('  ');
          return encoder.convert(decoded).replaceAll('\\n', '\\n│  ');
        } catch (_) {
          return data;
        }
      }
      return data.toString();
    } catch (_) {
      return data.toString();
    }
  }

  void _log(String message) {
    developer.log(message, name: 'DioClient');
  }
}
''');
    }

    final apiClientFile = File(path.join(networkDir, 'api_client.dart'));
    if (!apiClientFile.existsSync()) {
      apiClientFile.writeAsStringSync('''
import 'package:dio/dio.dart';
import 'api_exceptions.dart';
import 'logging_interceptor.dart';

/// Configurable API Client built on top of Dio with error handling and logging.
///
/// If an endpoint path starts with 'http://' or 'https://', it is treated as a
/// standalone full URL and the configured [baseUrl] is automatically ignored.
class ApiClient {
  final Dio _dio;

  ApiClient({Dio? dio, String? baseUrl})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl ?? '',
                connectTimeout: const Duration(seconds: 30),
                receiveTimeout: const Duration(seconds: 30),
                sendTimeout: const Duration(seconds: 30),
                headers: {
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
              ),
            ) {
    if (baseUrl != null && baseUrl.isNotEmpty) {
      _dio.options.baseUrl = baseUrl;
    }
    _dio.options.connectTimeout ??= const Duration(seconds: 30);
    _dio.options.receiveTimeout ??= const Duration(seconds: 30);
    _dio.options.sendTimeout ??= const Duration(seconds: 30);
    if (!_dio.interceptors.any((i) => i is LoggingInterceptor)) {
      _dio.interceptors.add(LoggingInterceptor());
    }
  }

  Dio get dio => _dio;

  String _resolvePath(String path) => path.trim();

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.get<T>(
        _resolvePath(path),
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw NetworkExceptions.fromDioError(e);
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.post<T>(
        _resolvePath(path),
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw NetworkExceptions.fromDioError(e);
    }
  }

  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.put<T>(
        _resolvePath(path),
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw NetworkExceptions.fromDioError(e);
    }
  }

  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.patch<T>(
        _resolvePath(path),
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw NetworkExceptions.fromDioError(e);
    }
  }

  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.delete<T>(
        _resolvePath(path),
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw NetworkExceptions.fromDioError(e);
    }
  }
}
''');
    }

    final networkInfoFile = File(path.join(networkDir, 'network_info.dart'));
    if (!networkInfoFile.existsSync()) {
      networkInfoFile.writeAsStringSync('''
abstract class NetworkInfo {
  Future<bool> get isConnected;
}
''');
    }
  }

  void createFeatureFolders(String featureName, String projectDir) {
    final basePath = path.join(projectDir, 'lib/features/$featureName');

    // Ensure base UseCase interface exists
    ensureCoreUsecaseExists(projectDir);

    // Ensure core network & error handling files exist
    ensureCoreNetworkExists(projectDir);

    // List of directories to be created based on the shown structure
    final directories = [
      '$basePath/data',
      '$basePath/data/datasources',
      '$basePath/data/models',
      '$basePath/data/repositories',
      '$basePath/domain',
      '$basePath/domain/entities',
      '$basePath/domain/repositories',
      '$basePath/domain/usecases',
      '$basePath/presentation',
      '$basePath/presentation/bloc',
      '$basePath/presentation/pages',
      '$basePath/presentation/widgets',
    ];

    for (final dir in directories) {
      final directory = Directory(dir);
      if (!directory.existsSync()) {
        directory.createSync(recursive: true);
        print('Created directory: $dir');
      } else {
        printWarning('Directory already exists: $dir');
      }
    }

    // Create the page file inside the pages folder
    createPageFile(featureName, basePath);

    // Create bloc files (bloc, event, state)
    createBlocFiles(featureName, basePath);

    // Create repository files
    createRepositoryFiles(featureName, basePath);

    // Create entity file
    createEntityFile(featureName, basePath);

    // Create model file
    createModelFile(featureName, basePath);

    // Create datasource file
    createDatasourceFile(featureName, basePath);

    // Create usecases
    createUsecaseFiles(featureName, basePath);
  }

  void createPageFile(String featureName, String basePath) {
    final snakeCaseName = toSnakeCase(featureName);
    final classNamePrefix = toPascalCase(featureName);
    final packageName = getPackageName(basePath);
    final pageFile =
        File('$basePath/presentation/pages/${snakeCaseName}_page.dart');

    if (!pageFile.existsSync()) {
      pageFile.writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:$packageName/core/dependency_injection/injection_container.dart';
import '../bloc/${snakeCaseName}_bloc.dart';
import '../bloc/${snakeCaseName}_state.dart';

class ${classNamePrefix}Page extends StatelessWidget {
  const ${classNamePrefix}Page({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<${classNamePrefix}Bloc>(
          create: (context) => sl<${classNamePrefix}Bloc>(),
        ),
      ],
      child: const ${classNamePrefix}View(),
    );
  }
}

class ${classNamePrefix}View extends StatelessWidget {
  const ${classNamePrefix}View({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('$classNamePrefix'),
      ),
      body: BlocBuilder<${classNamePrefix}Bloc, ${classNamePrefix}State>(
        builder: (context, state) {
          return Center(
            child: Text('Welcome to $classNamePrefix page!'),
          );
        },
      ),
    );
  }
}
''');
      print('Created page file: ${snakeCaseName}_page.dart');
    }
  }

  void createBlocFiles(String featureName, String basePath) {
    final snakeCaseName = toSnakeCase(featureName);
    final classNamePrefix = toPascalCase(featureName);
    final blocFile =
        File('$basePath/presentation/bloc/${snakeCaseName}_bloc.dart');
    final eventFile =
        File('$basePath/presentation/bloc/${snakeCaseName}_event.dart');
    final stateFile =
        File('$basePath/presentation/bloc/${snakeCaseName}_state.dart');

    final packageName = getPackageName(basePath);

    if (!blocFile.existsSync()) {
      blocFile.writeAsStringSync('''
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:$packageName/features/$featureName/domain/usecases/get_$snakeCaseName.dart';
import 'package:$packageName/features/$featureName/presentation/bloc/${snakeCaseName}_event.dart';
import 'package:$packageName/features/$featureName/presentation/bloc/${snakeCaseName}_state.dart';

class ${classNamePrefix}Bloc extends Bloc<${classNamePrefix}Event, ${classNamePrefix}State> {
  final Get$classNamePrefix get$classNamePrefix;

  ${classNamePrefix}Bloc({required this.get$classNamePrefix}) : super(${classNamePrefix}Initial()) {
    on<${classNamePrefix}Event>((event, emit) {
      // TODO: implement event handler
    });
  }
}
''');
      print('Created bloc file: ${snakeCaseName}_bloc.dart');
    }

    if (!eventFile.existsSync()) {
      eventFile.writeAsStringSync('''
import 'package:equatable/equatable.dart';

sealed class ${classNamePrefix}Event extends Equatable {
  const ${classNamePrefix}Event();

  @override
  List<Object> get props => [];
}
''');
      print('Created event file: ${snakeCaseName}_event.dart');
    }

    if (!stateFile.existsSync()) {
      stateFile.writeAsStringSync('''
import 'package:equatable/equatable.dart';

sealed class ${classNamePrefix}State extends Equatable {
  const ${classNamePrefix}State();

  @override
  List<Object> get props => [];
}

final class ${classNamePrefix}Initial extends ${classNamePrefix}State {}
''');
      print('Created state file: ${snakeCaseName}_state.dart');
    }
  }

  void createRepositoryFiles(String featureName, String basePath) {
    final snakeCaseName = toSnakeCase(featureName);
    final classNamePrefix = toPascalCase(featureName);
    final packageName = getPackageName(basePath);

    // Domain repository interface
    final repositoryFile =
        File('$basePath/domain/repositories/${snakeCaseName}_repository.dart');
    if (!repositoryFile.existsSync()) {
      repositoryFile.writeAsStringSync('''
import 'package:dartz/dartz.dart';
import 'package:$packageName/core/error/failures.dart';
import 'package:$packageName/features/$featureName/domain/entities/$snakeCaseName.dart';

abstract class ${classNamePrefix}Repository {
  Future<Either<Failure, $classNamePrefix>> get$classNamePrefix();
}
''');
      print('Created repository interface: ${snakeCaseName}_repository.dart');
    }

    // Data repository implementation
    final repositoryImplFile = File(
        '$basePath/data/repositories/${snakeCaseName}_repository_impl.dart');
    if (!repositoryImplFile.existsSync()) {
      repositoryImplFile.writeAsStringSync('''
import 'package:dartz/dartz.dart';
import 'package:$packageName/core/error/exceptions.dart';
import 'package:$packageName/core/error/failures.dart';
import 'package:$packageName/features/$featureName/data/datasources/${snakeCaseName}_datasource.dart';
import 'package:$packageName/features/$featureName/domain/entities/$snakeCaseName.dart';
import 'package:$packageName/features/$featureName/domain/repositories/${snakeCaseName}_repository.dart';

class ${classNamePrefix}RepositoryImpl implements ${classNamePrefix}Repository {
  final ${classNamePrefix}Datasource datasource;

  ${classNamePrefix}RepositoryImpl(this.datasource);

  @override
  Future<Either<Failure, $classNamePrefix>> get$classNamePrefix() async {
    try {
      final result = await datasource.get$classNamePrefix();
      return Right(result);
    } on ServerException catch (e) {
      return Left(ServerFailure(message: e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(message: e.message, statusCode: e.statusCode));
    } on AuthException catch (e) {
      return Left(AuthFailure(message: e.message, statusCode: e.statusCode));
    } on AppException catch (e) {
      return Left(ServerFailure(message: e.message, statusCode: e.statusCode));
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }
}
''');
      print(
          'Created repository implementation: ${snakeCaseName}_repository_impl.dart');
    }
  }

  void createEntityFile(String featureName, String basePath) {
    final snakeCaseName = toSnakeCase(featureName);
    final classNamePrefix = toPascalCase(featureName);

    final entityFile = File('$basePath/domain/entities/$snakeCaseName.dart');
    if (!entityFile.existsSync()) {
      entityFile.writeAsStringSync('''
import 'package:equatable/equatable.dart';

abstract class $classNamePrefix extends Equatable {
  const $classNamePrefix();

  String get id;
  String get name;

  @override
  List<Object?> get props => [id, name];
}
''');
      print('Created entity file: $snakeCaseName.dart');
    }
  }

  void createModelFile(String featureName, String basePath) {
    final snakeCaseName = toSnakeCase(featureName);
    final classNamePrefix = toPascalCase(featureName);
    final packageName = getPackageName(basePath);

    final modelFile = File('$basePath/data/models/${snakeCaseName}_model.dart');
    if (!modelFile.existsSync()) {
      modelFile.writeAsStringSync('''
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:$packageName/features/$featureName/domain/entities/$snakeCaseName.dart';

part '${snakeCaseName}_model.freezed.dart';
part '${snakeCaseName}_model.g.dart';

@freezed
abstract class ${classNamePrefix}Model extends $classNamePrefix with _\$${classNamePrefix}Model {
  const ${classNamePrefix}Model._();

  const factory ${classNamePrefix}Model({
    required String id,
    required String name,
  }) = _${classNamePrefix}Model;

  factory ${classNamePrefix}Model.fromJson(Map<String, dynamic> json) =>
      _\$${classNamePrefix}ModelFromJson(json);
}
''');
      print('Created model file: ${snakeCaseName}_model.dart');
    }
  }

  void createDatasourceFile(String featureName, String basePath) {
    final snakeCaseName = toSnakeCase(featureName);
    final classNamePrefix = toPascalCase(featureName);
    final packageName = getPackageName(basePath);

    final datasourceFile =
        File('$basePath/data/datasources/${snakeCaseName}_datasource.dart');
    if (!datasourceFile.existsSync()) {
      datasourceFile.writeAsStringSync('''
import 'package:$packageName/core/network/api_client.dart';
import 'package:$packageName/features/$featureName/data/models/${snakeCaseName}_model.dart';

abstract class ${classNamePrefix}Datasource {
  Future<${classNamePrefix}Model> get$classNamePrefix();
}

class ${classNamePrefix}DatasourceImpl implements ${classNamePrefix}Datasource {
  final ApiClient client;

  ${classNamePrefix}DatasourceImpl({required this.client});

  @override
  Future<${classNamePrefix}Model> get$classNamePrefix() async {
    // Example API request:
    // final response = await client.get('/$snakeCaseName');
    // return ${classNamePrefix}Model.fromJson(response.data);

    // Placeholder data
    return ${classNamePrefix}Model(
      id: '1',
      name: '$classNamePrefix Name',
    );
  }
}
''');
      print('Created datasource file: ${snakeCaseName}_datasource.dart');
    }
  }

  void createUsecaseFiles(String featureName, String basePath) {
    final snakeCaseName = toSnakeCase(featureName);
    final classNamePrefix = toPascalCase(featureName);
    final packageName = getPackageName(basePath);

    final usecaseFile =
        File('$basePath/domain/usecases/get_$snakeCaseName.dart');
    if (!usecaseFile.existsSync()) {
      usecaseFile.writeAsStringSync('''
import 'package:dartz/dartz.dart';
import 'package:$packageName/core/error/failures.dart';
import 'package:$packageName/core/usecase/usecase.dart';
import 'package:$packageName/features/$featureName/domain/entities/$snakeCaseName.dart';
import 'package:$packageName/features/$featureName/domain/repositories/${snakeCaseName}_repository.dart';

class Get$classNamePrefix extends UseCase<$classNamePrefix, NoParams> {
  final ${classNamePrefix}Repository repository;

  Get$classNamePrefix(this.repository);

  @override
  Future<Either<Failure, $classNamePrefix>> call([NoParams params = const NoParams()]) async {
    return await repository.get$classNamePrefix();
  }
}
''');
      print('Created usecase file: get_$snakeCaseName.dart');
    }
  }

  void addRouteToAppRoutes(
      String featureName, String pathName, String projectDir) {
    final routesFile =
        File(path.join(projectDir, 'lib/routes/app_routes.dart'));

    if (!routesFile.existsSync()) {
      printWarning('app_routes.dart file not found. Skipping route addition.');
      return;
    }

    final content = routesFile.readAsStringSync();
    final routeProp = toCamelCase(featureName);

    if (content.contains('static const $routeProp =')) {
      return;
    }

    final routesEntry = '''
  static const $routeProp = _Paths.$routeProp;''';
    final pathsEntry = '''
  static const $routeProp = '$pathName';''';
    final namesEntry = '''
  static const $routeProp = '$routeProp';''';

    final namesPathEntry = '''
  static const $routeProp = _Names.$routeProp;''';

    String updatedContent = content;

    if (content.contains('abstract class Routes {')) {
      updatedContent = updatedContent.replaceFirst(
        'abstract class Routes {',
        'abstract class Routes {\n$routesEntry',
      );
    }

    if (content.contains('abstract class _Paths {')) {
      updatedContent = updatedContent.replaceFirst(
        'abstract class _Paths {',
        'abstract class _Paths {\n$pathsEntry',
      );
    }

    if (content.contains('abstract class _Names {')) {
      updatedContent = updatedContent.replaceFirst(
        'abstract class _Names {',
        'abstract class _Names {\n$namesEntry',
      );
    }

    if (content.contains('abstract class Names {')) {
      updatedContent = updatedContent.replaceFirst(
        'abstract class Names {',
        'abstract class Names {\n$namesPathEntry',
      );
    }

    routesFile.writeAsStringSync(updatedContent);
    print('Updated routes in app_routes.dart');
  }

  void addRouteToAppPages(
      String featureName, String className, String projectDir) {
    final pagesFile = File(path.join(projectDir, 'lib/routes/app_pages.dart'));

    if (!pagesFile.existsSync()) {
      printWarning('app_pages.dart file not found. Skipping page addition.');
      return;
    }

    final content = pagesFile.readAsStringSync();
    if (content.contains('$className()')) {
      return;
    }

    final snakeCaseName = toSnakeCase(featureName);
    final routeProp = toCamelCase(featureName);
    final packageName = getPackageName(path.join(projectDir, 'lib'));

    final importEntry =
        "import 'package:$packageName/features/$featureName/presentation/pages/${snakeCaseName}_page.dart';\n";
    final routeEntry = '''
    GoRoute(
      name: Names.$routeProp,
      path: Routes.$routeProp,
      builder: (context, state) => const $className(),
    ),
''';

    String updatedContent;
    if (content.contains('routes: [')) {
      updatedContent = importEntry +
          content.replaceFirst(
            'routes: [',
            'routes: [\n$routeEntry',
          );
    } else {
      updatedContent = importEntry + content;
      printWarning(
          'Could not find "routes: [" in app_pages.dart. Route might need to be added manually.');
    }

    pagesFile.writeAsStringSync(updatedContent);
    print('Updated routes in app_pages.dart');
  }

  void addFeatureToInjectionContainer(String featureName, String projectDir) {
    final diFile = File(path.join(
        projectDir, 'lib/core/dependency_injection/injection_container.dart'));

    if (!diFile.existsSync()) {
      printWarning(
          'injection_container.dart file not found. Skipping DI registration.');
      return;
    }

    final content = diFile.readAsStringSync();
    final classNamePrefix = toPascalCase(featureName);
    final snakeCaseName = toSnakeCase(featureName);
    final packageName = getPackageName(path.join(projectDir, 'lib'));

    // Prevent duplicate registrations
    if (content.contains('${classNamePrefix}Bloc')) {
      return;
    }

    final imports = '''
import 'package:$packageName/features/$featureName/data/datasources/${snakeCaseName}_datasource.dart';
import 'package:$packageName/features/$featureName/data/repositories/${snakeCaseName}_repository_impl.dart';
import 'package:$packageName/features/$featureName/domain/repositories/${snakeCaseName}_repository.dart';
import 'package:$packageName/features/$featureName/domain/usecases/get_$snakeCaseName.dart';
import 'package:$packageName/features/$featureName/presentation/bloc/${snakeCaseName}_bloc.dart';
''';

    final blocEntry = '''
  // $classNamePrefix
  sl.registerFactory(() => ${classNamePrefix}Bloc(get$classNamePrefix: sl()));
''';

    final useCaseEntry = '''
  // $classNamePrefix
  sl.registerLazySingleton(() => Get$classNamePrefix(sl()));
''';

    final repositoryEntry = '''
  // $classNamePrefix
  sl.registerLazySingleton<${classNamePrefix}Repository>(
    () => ${classNamePrefix}RepositoryImpl(sl()),
  );
''';

    final datasourceEntry = '''
  // $classNamePrefix
  sl.registerLazySingleton<${classNamePrefix}Datasource>(
    () => ${classNamePrefix}DatasourceImpl(client: sl()),
  );
''';

    String updatedContent = imports + content;

    // Inject Blocs
    if (updatedContent.contains('// Register blocs')) {
      updatedContent = updatedContent.replaceFirst(
        '// Register blocs',
        '// Register blocs\n$blocEntry',
      );
    }

    // Inject Use cases
    if (updatedContent.contains('// Register use cases')) {
      updatedContent = updatedContent.replaceFirst(
        '// Register use cases',
        '// Register use cases\n$useCaseEntry',
      );
    } else if (updatedContent.contains('// Register repositories')) {
      updatedContent = updatedContent.replaceFirst(
        '// Register repositories',
        '// Register use cases\n$useCaseEntry\n  // Register repositories',
      );
    }

    // Inject Repositories
    if (updatedContent.contains('// Register repositories')) {
      updatedContent = updatedContent.replaceFirst(
        '// Register repositories',
        '// Register repositories\n$repositoryEntry',
      );
    }

    // Inject Data sources
    if (updatedContent.contains('// Register data sources')) {
      updatedContent = updatedContent.replaceFirst(
        '// Register data sources',
        '// Register data sources\n$datasourceEntry',
      );
    }

    diFile.writeAsStringSync(updatedContent);
    print('Updated dependency injection in injection_container.dart');
  }

  String getPackageName(String basePath) {
    // Try to determine the package name from pubspec.yaml by walking up directory tree
    try {
      var currentDir = Directory(path.canonicalize(path.absolute(basePath)));
      while (true) {
        final pubspecFile = File(path.join(currentDir.path, 'pubspec.yaml'));
        if (pubspecFile.existsSync()) {
          final content = pubspecFile.readAsStringSync();
          final nameRegex =
              RegExp(r'''^name:\s+['"]?([^'"\s\r\n]+)['"]?''', multiLine: true);
          final match = nameRegex.firstMatch(content);
          if (match != null && match.groupCount >= 1) {
            return match.group(1)!.trim();
          }
        }
        if (currentDir.path == currentDir.parent.path) {
          break;
        }
        currentDir = currentDir.parent;
      }
    } catch (e) {
      // Fallback if unable to determine package name
    }

    // Default fallback
    return 'app';
  }

  void printError(String message) {
    final pen = AnsiPen()..red();
    print(pen('❌ $message'));
  }

  void printSuccess(String message) {
    final pen = AnsiPen()..green();
    print(pen(message));
  }

  void printWarning(String message) {
    final pen = AnsiPen()..yellow();
    print(pen('⚠️ $message'));
  }
}
