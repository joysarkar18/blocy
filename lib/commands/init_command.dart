import 'dart:io';
import 'package:args/command_runner.dart';
import 'package:path/path.dart' as path;
import 'package:yaml/yaml.dart';
import 'package:yaml_edit/yaml_edit.dart';
import 'package:ansicolor/ansicolor.dart';
import 'feature_command.dart'; // Import the FeatureCommand class

class InitCommand extends Command {
  @override
  final name = 'init';

  @override
  final description = 'Initialize a Flutter project with BLoC architecture';

  InitCommand() {
    argParser.addOption(
      'project-dir',
      abbr: 'p',
      help: 'Path to the Flutter project',
      defaultsTo: '.',
    );
  }

  @override
  Future<void> run() async {
    final projectDir = argResults?['project-dir'] as String;

    // Check if it's a Flutter project
    final pubspecFile = File(path.join(projectDir, 'pubspec.yaml'));
    if (!pubspecFile.existsSync()) {
      printError('Cannot find pubspec.yaml. Are you in a Flutter project?');
      exit(1);
    }

    try {
      final pubspecContent = pubspecFile.readAsStringSync();
      final pubspec = loadYaml(pubspecContent);

      if (pubspec['dependencies'] == null ||
          pubspec['dependencies']['flutter'] == null) {
        printError('This does not appear to be a Flutter project.');
        exit(1);
      }

      print('🚀 Initializing BlocY in ${path.absolute(projectDir)}');

      // Add dependencies
      await addDependencies(projectDir);

      // Create folder structure
      createFolderStructure(projectDir);

      // Create basic files
      createBaseFiles(projectDir);

      printSuccess('✅ BlocY initialization complete!');

      // Generate home feature automatically
      print('\n🏠 Creating home feature...');
      updateTestFiles(projectDir);
      await createHomeFeature(projectDir);

      print('\nRun "flutter pub get" to install dependencies.');
      print('Run "dart run build_runner build --delete-conflicting-outputs" to generate Freezed models.');
    } catch (e) {
      printError('Failed to initialize BlocY: $e');
      exit(1);
    }
  }

  Future<void> createHomeFeature(String projectDir) async {
    try {
      // Create a command runner specifically for the feature command
      final featureCommand = FeatureCommand();

      // Create a command runner
      final runner = CommandRunner('blocy', 'BLoC CLI')
        ..addCommand(featureCommand);

      // Run the feature command with home argument
      await runner.run(['feature', 'home', '--project-dir', projectDir]);
    } catch (e) {
      printWarning('Could not create home feature automatically: $e');
      printWarning('You can manually create it by running: blocy feature home');
    }
  }

  Future<void> addDependencies(String projectDir) async {
    print('📦 Adding dependencies...');

    final pubspecFile = File(path.join(projectDir, 'pubspec.yaml'));
    final pubspecContent = pubspecFile.readAsStringSync();

    final yamlEditor = YamlEditor(pubspecContent);

    // Add dependencies
    final dependencies = {
      'bloc': '^8.1.4',
      'flutter_bloc': '^8.1.6',
      'go_router': '^14.8.1',
      'dartz': '^0.10.1',
      'get_it': '^7.7.0',
      'equatable': '^2.0.7',
      'dio': '^5.7.0',
      'intl': '>=0.19.0 <1.0.0',
      'freezed_annotation': '^3.0.0',
      'json_annotation': '^4.9.0',
    };

    for (final dep in dependencies.entries) {
      // If intl is already present in dependencies, keep the user's existing constraint
      if (dep.key == 'intl') {
        try {
          final existingIntl = yamlEditor.parseAt(['dependencies', 'intl']);
          if (existingIntl.value != null) {
            continue;
          }
        } catch (_) {}
      }

      try {
        yamlEditor.update(['dependencies', dep.key], dep.value);
      } catch (_) {
        try {
          yamlEditor.appendToList(['dependencies'], {dep.key: dep.value});
        } catch (e) {
          print('Warning: Could not add dependency ${dep.key}: $e');
        }
      }
    }

    // Add dev_dependencies
    final devDependencies = {
      'build_runner': '^2.4.15',
      'freezed': '^3.0.0',
      'json_serializable': '^6.9.4',
    };

    for (final dep in devDependencies.entries) {
      try {
        yamlEditor.update(['dev_dependencies', dep.key], dep.value);
      } catch (_) {
        try {
          yamlEditor.update(['dev_dependencies'], {dep.key: dep.value});
        } catch (_) {
          try {
            yamlEditor.appendToList(['dev_dependencies'], {dep.key: dep.value});
          } catch (e) {
            print('Warning: Could not add dev dependency ${dep.key}: $e');
          }
        }
      }
    }

    // Add flutter_localizations dependency
    try {
      yamlEditor.update(
          ['dependencies', 'flutter_localizations'], {'sdk': 'flutter'});
    } catch (_) {
      try {
        yamlEditor.appendToList([
          'dependencies'
        ], {
          'flutter_localizations': {'sdk': 'flutter'}
        });
      } catch (e) {
        print('Warning: Could not add flutter_localizations: $e');
      }
    }

    // Add flutter_assets configuration
    final assetPaths = [
      'assets/icons/',
      'assets/animations/',
      'assets/images/',
      'assets/audios/',
    ];

    try {
      yamlEditor.update([
        'flutter_assets'
      ], {
        'assets_path': assetPaths,
        'output_path': 'lib/generated/',
        'filename': 'assets.dart',
        'field_prefix': null,
        'classname': 'Assets',
      });
    } catch (e) {
      print('Warning: Could not configure flutter_assets: $e');
    }

    // Add assets and generate: true to flutter section
    try {
      yamlEditor.update(['flutter', 'assets'], assetPaths);
    } catch (_) {
      try {
        yamlEditor.update(['flutter'], {'assets': assetPaths});
      } catch (e) {
        print('Warning: Could not add assets to flutter section: $e');
      }
    }

    try {
      yamlEditor.update(['flutter', 'generate'], true);
    } catch (e) {
      print('Warning: Could not enable flutter code generation: $e');
    }

    // Write modified pubspec back to file
    var modifiedYaml = yamlEditor.toString();
    modifiedYaml =
        modifiedYaml.replaceAll('field_prefix: null', 'field_prefix:');
    pubspecFile.writeAsStringSync(modifiedYaml);
    print('Dependencies and asset configurations added to pubspec.yaml');
  }

  void createFolderStructure(String projectDir) {
    print('📁 Creating folder structure...');

    // Create asset folders
    final assetDirs = [
      path.join(projectDir, 'assets', 'icons'),
      path.join(projectDir, 'assets', 'animations'),
      path.join(projectDir, 'assets', 'images'),
      path.join(projectDir, 'assets', 'audios'),
    ];

    for (final dir in assetDirs) {
      createFolder(dir);
      final gitkeep = File(path.join(dir, '.gitkeep'));
      if (!gitkeep.existsSync()) {
        gitkeep.writeAsStringSync('');
      }
    }

    // Create generated directory for assets
    final generatedDir = path.join(projectDir, 'lib', 'generated');
    createFolder(generatedDir);
    final assetsDart = File(path.join(generatedDir, 'assets.dart'));
    if (!assetsDart.existsSync()) {
      assetsDart.writeAsStringSync('''
class Assets {
  Assets._();
}
''');
    }

    final libDir = path.join(projectDir, 'lib');

    // Create main folders
    createFolder(path.join(libDir, 'core'));
    createFolder(path.join(libDir, 'features'));
    createFolder(path.join(libDir, 'l10n'));
    createFolder(path.join(libDir, 'routes'));
    createFolder(path.join(libDir, 'services'));
    createFolder(path.join(libDir, 'widgets'));

    // Create core subfolders
    createFolder(path.join(libDir, 'core', 'constants'));
    createFolder(path.join(libDir, 'core', 'dependency_injection'));
    createFolder(path.join(libDir, 'core', 'error'));
    createFolder(path.join(libDir, 'core', 'network'));
    createFolder(path.join(libDir, 'core', 'themes'));
    createFolder(path.join(libDir, 'core', 'usecase'));
    createFolder(path.join(libDir, 'core', 'utils'));
  }

  void createBaseFiles(String projectDir) {
    print('📝 Creating base files...');

    final libDir = path.join(projectDir, 'lib');

    // Create dependency injection setup
    final diFile = File(path.join(
        libDir, 'core', 'dependency_injection', 'injection_container.dart'));
    diFile.writeAsStringSync('''
import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import '../constants/api_endpoints.dart';
import '../network/api_client.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // Register services
  sl.registerLazySingleton<Dio>(
    () => Dio(
      BaseOptions(
        baseUrl: ApiEndpoints.baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    ),
  );
  sl.registerLazySingleton<ApiClient>(() => ApiClient(dio: sl()));
  
  // Register blocs
  
  // Register use cases
  
  // Register repositories
  
  // Register data sources
}
''');

    // Create usecase interface
    final usecaseFile =
        File(path.join(libDir, 'core', 'usecase', 'usecase.dart'));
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

    // Create exceptions
    final exceptionFile =
        File(path.join(libDir, 'core', 'error', 'exceptions.dart'));
    exceptionFile.writeAsStringSync('''
/// Base class for application exceptions
class AppException implements Exception {
  final String message;
  final int? statusCode;

  const AppException({required this.message, this.statusCode});

  @override
  String toString() => 'AppException: \$message (statusCode: \$statusCode)';
}

/// Thrown when server responds with an error (4xx, 5xx)
class ServerException extends AppException {
  const ServerException({required super.message, super.statusCode});
}

/// Thrown when connection fails, timeout, or no internet
class NetworkException extends AppException {
  const NetworkException({required super.message, super.statusCode});
}

/// Thrown when cache operation fails
class CacheException extends AppException {
  const CacheException({required super.message, super.statusCode});
}

/// Thrown on 401 Unauthorized or 403 Forbidden
class AuthException extends AppException {
  const AuthException({required super.message, super.statusCode});
}

/// Thrown on 422 Unprocessable Entity with field validation errors
class ValidationException extends AppException {
  final Map<String, dynamic>? errors;

  const ValidationException({
    required super.message,
    super.statusCode = 422,
    this.errors,
  });
}
''');

    // Create error handler
    final errorFile = File(path.join(libDir, 'core', 'error', 'failures.dart'));
    errorFile.writeAsStringSync('''
import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  final String message;
  final int? statusCode;

  const Failure({required this.message, this.statusCode});

  @override
  List<Object?> get props => [message, statusCode];
}

class ServerFailure extends Failure {
  const ServerFailure({required super.message, super.statusCode});
}

class CacheFailure extends Failure {
  const CacheFailure({required super.message, super.statusCode});
}

class NetworkFailure extends Failure {
  const NetworkFailure({required super.message, super.statusCode});
}

class AuthFailure extends Failure {
  const AuthFailure({required super.message, super.statusCode});
}

class ValidationFailure extends Failure {
  final Map<String, dynamic>? errors;

  const ValidationFailure({required super.message, super.statusCode, this.errors});

  @override
  List<Object?> get props => [message, statusCode, errors];
}

class UnknownFailure extends Failure {
  const UnknownFailure({required super.message, super.statusCode});
}
''');

    // Create network error mapper
    final apiExceptionFile =
        File(path.join(libDir, 'core', 'network', 'api_exceptions.dart'));
    apiExceptionFile.writeAsStringSync('''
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

    // Create beautiful Dio logging interceptor
    final loggerFile =
        File(path.join(libDir, 'core', 'network', 'logging_interceptor.dart'));
    loggerFile.writeAsStringSync('''
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:dio/dio.dart';

/// A beautiful logger interceptor for Dio requests, responses, and errors.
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

    // Create ApiClient with Dio
    final apiClientFile =
        File(path.join(libDir, 'core', 'network', 'api_client.dart'));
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

    // Create network info contract
    final networkInfoFile =
        File(path.join(libDir, 'core', 'network', 'network_info.dart'));
    networkInfoFile.writeAsStringSync('''
/// Contract for checking network connection availability.
abstract class NetworkInfo {
  Future<bool> get isConnected;
}
''');

    // Create l10n configuration file
    final l10nFile = File(path.join(projectDir, 'l10n.yaml'));
    l10nFile.writeAsStringSync('''
arb-dir: lib/l10n
template-arb-file: app_en.arb
output-localization-file: app_localizations.dart
''');

    // Create ARB translation files
    final enArbFile = File(path.join(libDir, 'l10n', 'app_en.arb'));
    enArbFile.writeAsStringSync('''
{
  "@@locale": "en",
  "appTitle": "Flutter App",
  "@appTitle": {
    "description": "The title of the application"
  },
  "welcomeMessage": "Welcome to Clean Architecture",
  "@welcomeMessage": {
    "description": "Welcome message displayed on the home page"
  }
}
''');

    final esArbFile = File(path.join(libDir, 'l10n', 'app_es.arb'));
    esArbFile.writeAsStringSync('''
{
  "@@locale": "es",
  "appTitle": "Aplicación Flutter",
  "welcomeMessage": "Bienvenido a Clean Architecture"
}
''');

    // Create l10n extensions
    final l10nExtensionFile =
        File(path.join(libDir, 'core', 'utils', 'l10n_extensions.dart'));
    l10nExtensionFile.writeAsStringSync('''
import 'package:flutter/widgets.dart';

/// Extension on [BuildContext] for easy localization access.
///
/// Example usage after running `flutter gen-l10n`:
/// ```dart
/// // Text(context.l10n.welcomeMessage)
/// ```
extension LocalizationExtension on BuildContext {
  // Add quick getters or wrappers for AppLocalizations.of(this)
}
''');

    // Create app constants
    final constantsFile =
        File(path.join(libDir, 'core', 'constants', 'app_constants.dart'));
    constantsFile.writeAsStringSync('''
class AppConstants {
  AppConstants._();

  static const String appName = 'Flutter App';
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);
}
''');

    // Create API endpoints constants
    final apiEndpointsFile =
        File(path.join(libDir, 'core', 'constants', 'api_endpoints.dart'));
    apiEndpointsFile.writeAsStringSync('''
class ApiEndpoints {
  ApiEndpoints._();

  static const String baseUrl = 'https://api.example.com';
}
''');

    // Create global BlocObserver
    final blocObserverFile =
        File(path.join(libDir, 'core', 'utils', 'app_bloc_observer.dart'));
    blocObserverFile.writeAsStringSync('''
import 'dart:developer' as developer;
import 'package:flutter_bloc/flutter_bloc.dart';

/// Global BlocObserver for logging state transitions and errors.
class AppBlocObserver extends BlocObserver {
  @override
  void onChange(BlocBase bloc, Change change) {
    super.onChange(bloc, change);
    developer.log('onChange(\${bloc.runtimeType}, \$change)', name: 'BLoC');
  }

  @override
  void onError(BlocBase bloc, Object error, StackTrace stackTrace) {
    developer.log('onError(\${bloc.runtimeType}, \$error)',
        name: 'BLoC', error: error, stackTrace: stackTrace);
    super.onError(bloc, error, stackTrace);
  }
}
''');

    // Create route configuration
    final routeFile = File(path.join(libDir, 'routes', 'app_pages.dart'));
    routeFile.writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'app_routes.dart';


final router = GoRouter(
  initialLocation: '/home',
  navigatorKey: GlobalNavigation.instance.navigatorKey,
  routes: [

  ],
);

class GlobalNavigation {
  static final GlobalNavigation instance = GlobalNavigation._internal();
  GlobalNavigation._internal();

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
}

''');

    // Create route configuration
    final pageFile = File(path.join(libDir, 'routes', 'app_routes.dart'));
    pageFile.writeAsStringSync('''
abstract class Routes {
  Routes._();
}

abstract class _Paths {
  _Paths._();
}

abstract class _Names {
  _Names._();
}

abstract class Names {
  Names._();
}
''');

    // Create colors setup
    final colorFile =
        File(path.join(libDir, 'core', 'themes', 'app_colors.dart'));
    colorFile.writeAsStringSync('''
import 'package:flutter/material.dart';

/// Application Colors palette with light (bright) and dark theme divisions.
class AppColors {
  AppColors._();

  // ==========================================
  // Brand & Accent Colors (Common)
  // ==========================================
  static Color get primary => const Color(0xFF2563EB); // Royal Blue
  static Color get primaryLight => const Color(0xFF60A5FA);
  static Color get primaryDark => const Color(0xFF1D4ED8);
  static Color get secondary => const Color(0xFF7C3AED); // Purple
  static Color get secondaryLight => const Color(0xFFA78BFA);
  static Color get secondaryDark => const Color(0xFF5B21B6);
  static Color get accent => const Color(0xFF06B6D4); // Cyan

  // ==========================================
  // Semantic Colors
  // ==========================================
  static Color get success => const Color(0xFF10B981);
  static Color get successLight => const Color(0xFFD1FAE5);
  static Color get warning => const Color(0xFFF59E0B);
  static Color get warningLight => const Color(0xFFFEF3C7);
  static Color get error => const Color(0xFFEF4444);
  static Color get errorLight => const Color(0xFFFEE2E2);
  static Color get info => const Color(0xFF3B82F6);
  static Color get infoLight => const Color(0xFFDBEAFE);

  // ==========================================
  // Neutral Colors
  // ==========================================
  static Color get white => const Color(0xFFFFFFFF);
  static Color get black => const Color(0xFF000000);
  static Color get transparent => const Color(0x00000000);
  static Color get grey50 => const Color(0xFFF9FAFB);
  static Color get grey100 => const Color(0xFFF3F4F6);
  static Color get grey200 => const Color(0xFFE5E7EB);
  static Color get grey300 => const Color(0xFFD1D5DB);
  static Color get grey400 => const Color(0xFF9CA3AF);
  static Color get grey500 => const Color(0xFF6B7280);
  static Color get grey600 => const Color(0xFF4B5563);
  static Color get grey700 => const Color(0xFF374151);
  static Color get grey800 => const Color(0xFF1F2937);
  static Color get grey900 => const Color(0xFF111827);

  // ==========================================
  // Bright / Light Theme Colors
  // ==========================================
  static Color get lightBackground => const Color(0xFFF8FAFC);
  static Color get lightSurface => const Color(0xFFFFFFFF);
  static Color get lightCard => const Color(0xFFFFFFFF);
  static Color get lightTextPrimary => const Color(0xFF0F172A);
  static Color get lightTextSecondary => const Color(0xFF64748B);
  static Color get lightTextDisabled => const Color(0xFF94A3B8);
  static Color get lightBorder => const Color(0xFFE2E8F0);
  static Color get lightDivider => const Color(0xFFE2E8F0);
  static Color get lightIcon => const Color(0xFF334155);
  static Color get lightAppBar => const Color(0xFFFFFFFF);

  // ==========================================
  // Dark Theme Colors
  // ==========================================
  static Color get darkBackground => const Color(0xFF0F172A);
  static Color get darkSurface => const Color(0xFF1E293B);
  static Color get darkCard => const Color(0xFF1E293B);
  static Color get darkTextPrimary => const Color(0xFFF8FAFC);
  static Color get darkTextSecondary => const Color(0xFF94A3B8);
  static Color get darkTextDisabled => const Color(0xFF64748B);
  static Color get darkBorder => const Color(0xFF334155);
  static Color get darkDivider => const Color(0xFF334155);
  static Color get darkIcon => const Color(0xFF94A3B8);
  static Color get darkAppBar => const Color(0xFF1E293B);

  // ==========================================
  // Divided Theme Accessors
  // ==========================================
  static final AppThemeColors light = AppThemeColors(
    background: lightBackground,
    surface: lightSurface,
    card: lightCard,
    textPrimary: lightTextPrimary,
    textSecondary: lightTextSecondary,
    textDisabled: lightTextDisabled,
    border: lightBorder,
    divider: lightDivider,
    icon: lightIcon,
    appBar: lightAppBar,
  );

  static final AppThemeColors dark = AppThemeColors(
    background: darkBackground,
    surface: darkSurface,
    card: darkCard,
    textPrimary: darkTextPrimary,
    textSecondary: darkTextSecondary,
    textDisabled: darkTextDisabled,
    border: darkBorder,
    divider: darkDivider,
    icon: darkIcon,
    appBar: darkAppBar,
  );
}

/// Theme-specific color mapping for light and dark modes.
class AppThemeColors {
  final Color background;
  final Color surface;
  final Color card;
  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;
  final Color border;
  final Color divider;
  final Color icon;
  final Color appBar;

  const AppThemeColors({
    required this.background,
    required this.surface,
    required this.card,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.border,
    required this.divider,
    required this.icon,
    required this.appBar,
  });
}
''');

    // Create themes setup
    final themeFile =
        File(path.join(libDir, 'core', 'themes', 'app_theme.dart'));
    themeFile.writeAsStringSync('''
import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.light.background,
      colorScheme: ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: AppColors.light.surface,
        error: AppColors.error,
        onPrimary: AppColors.white,
        onSecondary: AppColors.white,
        onSurface: AppColors.light.textPrimary,
        onError: AppColors.white,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.light.appBar,
        foregroundColor: AppColors.light.textPrimary,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: AppColors.light.icon),
      ),
      cardTheme: CardThemeData(
        color: AppColors.light.card,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.light.border, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.light.divider,
        thickness: 1,
      ),
      iconTheme: IconThemeData(
        color: AppColors.light.icon,
      ),
      textTheme: TextTheme(
        headlineLarge: TextStyle(color: AppColors.light.textPrimary, fontWeight: FontWeight.bold),
        headlineMedium: TextStyle(color: AppColors.light.textPrimary, fontWeight: FontWeight.bold),
        bodyLarge: TextStyle(color: AppColors.light.textPrimary),
        bodyMedium: TextStyle(color: AppColors.light.textSecondary),
        bodySmall: TextStyle(color: AppColors.light.textDisabled),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: AppColors.primaryLight,
      scaffoldBackgroundColor: AppColors.dark.background,
      colorScheme: ColorScheme.dark(
        primary: AppColors.primaryLight,
        secondary: AppColors.secondaryLight,
        surface: AppColors.dark.surface,
        error: AppColors.error,
        onPrimary: AppColors.dark.background,
        onSecondary: AppColors.dark.background,
        onSurface: AppColors.dark.textPrimary,
        onError: AppColors.white,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.dark.appBar,
        foregroundColor: AppColors.dark.textPrimary,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: AppColors.dark.icon),
      ),
      cardTheme: CardThemeData(
        color: AppColors.dark.card,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.dark.border, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.dark.divider,
        thickness: 1,
      ),
      iconTheme: IconThemeData(
        color: AppColors.dark.icon,
      ),
      textTheme: TextTheme(
        headlineLarge: TextStyle(color: AppColors.dark.textPrimary, fontWeight: FontWeight.bold),
        headlineMedium: TextStyle(color: AppColors.dark.textPrimary, fontWeight: FontWeight.bold),
        bodyLarge: TextStyle(color: AppColors.dark.textPrimary),
        bodyMedium: TextStyle(color: AppColors.dark.textSecondary),
        bodySmall: TextStyle(color: AppColors.dark.textDisabled),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryLight,
          foregroundColor: AppColors.dark.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }
}
''');

    // Update main.dart file
    final mainFile = File(path.join(libDir, 'main.dart'));
    if (mainFile.existsSync()) {
      mainFile.writeAsStringSync('''
import 'app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/dependency_injection/injection_container.dart' as di;
import 'core/utils/app_bloc_observer.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = AppBlocObserver();
  await di.init();
  runApp(const MyApp());
}
''');
    }

    // Create app.dart file (not checking if exists)
    final appFile = File(path.join(libDir, 'app.dart'));
    appFile.writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/dependency_injection/injection_container.dart';
import 'core/themes/app_theme.dart';
import 'routes/app_pages.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        // Provide global or app-level Blocs here using GetIt:
        // BlocProvider<AuthBloc>(create: (context) => sl<AuthBloc>()),
      ],
      child: MaterialApp.router(
        title: 'Flutter App',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        routerConfig: router,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('en'),
          Locale('es'),
        ],
      ),
    );
  }
}
''');
  }

  void updateTestFiles(String projectDir) {
    print('🧪 Updating test files...');
    final testDir = path.join(projectDir, 'test');

    // Update widget_test.dart if it exists
    final widgetTestFile = File(path.join(testDir, 'widget_test.dart'));
    if (widgetTestFile.existsSync()) {
      var content = widgetTestFile.readAsStringSync();

      // Determine package name for clean package imports
      String? packageName;
      try {
        final pubspecFile = File(path.join(projectDir, 'pubspec.yaml'));
        if (pubspecFile.existsSync()) {
          final pubspecContent = pubspecFile.readAsStringSync();
          final nameRegex =
              RegExp(r'''^name:\s+['"]?([^'"\s\r\n]+)['"]?''', multiLine: true);
          final match = nameRegex.firstMatch(pubspecContent);
          if (match != null && match.groupCount >= 1) {
            packageName = match.group(1)!.trim();
          }
        }
      } catch (_) {}

      final appImport = packageName != null
          ? "import 'package:$packageName/app.dart';"
          : "import '../lib/app.dart';";

      // Add import for app.dart if not already present
      if (!content.contains("app.dart")) {
        if (packageName != null &&
            content.contains("import 'package:$packageName/main.dart';")) {
          content = content.replaceAll(
            "import 'package:$packageName/main.dart';",
            "import 'package:$packageName/main.dart';\n$appImport",
          );
        } else if (content.contains("import '../lib/main.dart';")) {
          content = content.replaceAll(
            "import '../lib/main.dart';",
            "import '../lib/main.dart';\n$appImport",
          );
        } else {
          final importIndex = content.lastIndexOf("import ");
          if (importIndex != -1) {
            final endOfImportLine = content.indexOf(';', importIndex) + 1;
            content =
                '${content.substring(0, endOfImportLine)}\n$appImport${content.substring(endOfImportLine)}';
          }
        }

        widgetTestFile.writeAsStringSync(content);
        print('Updated widget_test.dart with app.dart import');
      }
    } else {
      print('No widget_test.dart found, skipping test file updates');
    }
  }

  void createFolder(String path) {
    final directory = Directory(path);
    if (!directory.existsSync()) {
      directory.createSync(recursive: true);
    }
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
