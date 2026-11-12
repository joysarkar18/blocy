import 'dart:io';
import 'package:args/command_runner.dart';
import 'package:blocy/commands/feature_command.dart';
import 'package:blocy/commands/init_command.dart';
import 'package:path/path.dart' as path;

void main() async {
  print('🧪 Running BlocY tests...');

  testCaseConversion();
  await testInitAndFeatureGeneration();

  print('\n🎉 All tests passed successfully!');
}

void testCaseConversion() {
  print('\n[1/2] Testing case conversion functions...');
  final featureCmd = FeatureCommand();

  void expectEq(String actual, String expected, String message) {
    if (actual != expected) {
      throw AssertionError('$message: Expected "$expected" but got "$actual"');
    }
  }

  // SnakeCase tests
  expectEq(featureCmd.toSnakeCase('user_profile'), 'user_profile',
      'snake_case from snake_case');
  expectEq(featureCmd.toSnakeCase('UserProfile'), 'user_profile',
      'snake_case from PascalCase');
  expectEq(featureCmd.toSnakeCase('user-profile'), 'user_profile',
      'snake_case from kebab-case');
  expectEq(featureCmd.toSnakeCase('user profile'), 'user_profile',
      'snake_case from spaced string');
  expectEq(
      featureCmd.toSnakeCase('home'), 'home', 'snake_case from single word');

  // PascalCase tests
  expectEq(featureCmd.toPascalCase('user_profile'), 'UserProfile',
      'PascalCase from snake_case');
  expectEq(featureCmd.toPascalCase('UserProfile'), 'UserProfile',
      'PascalCase from PascalCase');
  expectEq(featureCmd.toPascalCase('user-profile'), 'UserProfile',
      'PascalCase from kebab-case');
  expectEq(featureCmd.toPascalCase('user profile'), 'UserProfile',
      'PascalCase from spaced string');
  expectEq(
      featureCmd.toPascalCase('home'), 'Home', 'PascalCase from single word');

  // CamelCase tests
  expectEq(featureCmd.toCamelCase('user_profile'), 'userProfile',
      'camelCase from snake_case');
  expectEq(featureCmd.toCamelCase('UserProfile'), 'userProfile',
      'camelCase from PascalCase');
  expectEq(
      featureCmd.toCamelCase('home'), 'home', 'camelCase from single word');

  print('✅ Case conversion assertions passed!');
}

Future<void> testInitAndFeatureGeneration() async {
  print('\n[2/2] Testing InitCommand and FeatureCommand generation...');

  final tempDir = Directory.systemTemp.createTempSync('blocy_test_project_');
  try {
    final projectDir = tempDir.path;

    // Create a mock Flutter pubspec.yaml
    final pubspecFile = File(path.join(projectDir, 'pubspec.yaml'));
    pubspecFile.writeAsStringSync('''
name: mock_app
description: A mock flutter app.
version: 1.0.0+1
environment:
  sdk: ">=3.0.0 <4.0.0"
dependencies:
  flutter:
    sdk: flutter
''');

    // Create mock lib/main.dart
    final libDir = Directory(path.join(projectDir, 'lib'))..createSync();
    File(path.join(libDir.path, 'main.dart'))
        .writeAsStringSync('void main() {}');

    // Run blocy init
    final runner = CommandRunner('blocy', 'CLI tool')
      ..addCommand(InitCommand())
      ..addCommand(FeatureCommand());

    print('Running blocy init...');
    await runner.run(['init', '--project-dir', projectDir]);

    // Assert asset folders and pubspec configurations were created
    final expectedAssetDirs = [
      'assets/icons',
      'assets/animations',
      'assets/images',
      'assets/audios',
    ];
    for (final assetDir in expectedAssetDirs) {
      final dir = Directory(path.join(projectDir, assetDir));
      if (!dir.existsSync()) {
        throw AssertionError('Asset directory $assetDir was not created!');
      }
      final gitkeep = File(path.join(dir.path, '.gitkeep'));
      if (!gitkeep.existsSync()) {
        throw AssertionError('.gitkeep in $assetDir was not created!');
      }
    }
    final generatedAssets =
        File(path.join(projectDir, 'lib/generated/assets.dart'));
    if (!generatedAssets.existsSync()) {
      throw AssertionError('lib/generated/assets.dart was not created!');
    }
    print('  ✓ Asset directories and lib/generated/assets.dart created');

    final updatedPubspec = pubspecFile.readAsStringSync();
    if (!updatedPubspec.contains('flutter_assets:') ||
        !updatedPubspec.contains('assets/icons/') ||
        !updatedPubspec.contains('assets/animations/') ||
        !updatedPubspec.contains('assets/images/') ||
        !updatedPubspec.contains('assets/audios/') ||
        !updatedPubspec.contains('output_path: lib/generated/') ||
        !updatedPubspec.contains('filename: assets.dart') ||
        !updatedPubspec.contains('classname: Assets')) {
      throw AssertionError('pubspec.yaml missing flutter_assets configuration');
    }
    if (!updatedPubspec.contains('freezed_annotation:') ||
        !updatedPubspec.contains('json_annotation:') ||
        !updatedPubspec.contains('build_runner:') ||
        !updatedPubspec.contains('freezed:') ||
        !updatedPubspec.contains('json_serializable:')) {
      throw AssertionError(
          'pubspec.yaml missing Freezed / json_serializable dependencies');
    }
    print(
        '  ✓ pubspec.yaml contains flutter_assets and Freezed/json_serializable configurations');

    // Assert UseCase base class was created
    final coreUsecaseFile =
        File(path.join(projectDir, 'lib/core/usecase/usecase.dart'));
    if (!coreUsecaseFile.existsSync()) {
      throw AssertionError('lib/core/usecase/usecase.dart was not created!');
    }
    final coreUsecaseContent = coreUsecaseFile.readAsStringSync();
    if (!coreUsecaseContent.contains('abstract class UseCase<T, Params>')) {
      throw AssertionError('UseCase base class missing from usecase.dart');
    }
    if (!coreUsecaseContent.contains('class NoParams extends Equatable')) {
      throw AssertionError('NoParams class missing from usecase.dart');
    }
    print(
        '  ✓ lib/core/usecase/usecase.dart exists and has UseCase<Type, Params> & NoParams');

    // Assert Home feature usecase extends UseCase<Home, NoParams>
    final homeUsecaseFile = File(path.join(
        projectDir, 'lib/features/home/domain/usecases/get_home.dart'));
    if (!homeUsecaseFile.existsSync()) {
      throw AssertionError('Home usecase file was not created!');
    }
    final homeUsecaseContent = homeUsecaseFile.readAsStringSync();
    if (!homeUsecaseContent
        .contains('class GetHome extends UseCase<Home, NoParams>')) {
      throw AssertionError(
          'GetHome use case does not extend UseCase<Home, NoParams>!\nContent:\n$homeUsecaseContent');
    }
    if (!homeUsecaseContent
        .contains('package:mock_app/core/usecase/usecase.dart')) {
      throw AssertionError(
          'GetHome use case missing import for core/usecase/usecase.dart');
    }
    print('  ✓ Home usecase extends UseCase<Home, NoParams>');

    // Assert AppColors and AppTheme files were created
    final appColorsFile =
        File(path.join(projectDir, 'lib/core/themes/app_colors.dart'));
    if (!appColorsFile.existsSync()) {
      throw AssertionError('lib/core/themes/app_colors.dart was not created!');
    }
    final appColorsContent = appColorsFile.readAsStringSync();
    if (!appColorsContent.contains('class AppColors') ||
        !appColorsContent.contains('static Color get primary') ||
        !appColorsContent.contains('static final AppThemeColors light') ||
        !appColorsContent.contains('static final AppThemeColors dark')) {
      throw AssertionError(
          'AppColors missing required static getters or light/dark theme divisions');
    }
    print(
        '  ✓ lib/core/themes/app_colors.dart exists with AppColors, static getters, and bright/dark divisions');

    final appThemeFile =
        File(path.join(projectDir, 'lib/core/themes/app_theme.dart'));
    if (!appThemeFile.existsSync()) {
      throw AssertionError('lib/core/themes/app_theme.dart was not created!');
    }
    final appThemeContent = appThemeFile.readAsStringSync();
    if (!appThemeContent.contains('AppColors.light') ||
        !appThemeContent.contains('AppColors.dark') ||
        !appThemeContent.contains('static ThemeData get lightTheme') ||
        !appThemeContent.contains('static ThemeData get darkTheme')) {
      throw AssertionError(
          'AppTheme does not properly implement themes using AppColors');
    }
    print(
        '  ✓ lib/core/themes/app_theme.dart implements lightTheme and darkTheme using AppColors');

    // Assert ApiClient, LoggingInterceptor, NetworkExceptions, and Exceptions were created
    final apiClientFile =
        File(path.join(projectDir, 'lib/core/network/api_client.dart'));
    if (!apiClientFile.existsSync()) {
      throw AssertionError('lib/core/network/api_client.dart was not created!');
    }
    final apiClientContent = apiClientFile.readAsStringSync();
    if (!apiClientContent.contains('class ApiClient') ||
        !apiClientContent.contains('Future<Response<T>> get<T>') ||
        !apiClientContent.contains('Future<Response<T>> post<T>')) {
      throw AssertionError('ApiClient missing required HTTP methods');
    }
    print('  ✓ lib/core/network/api_client.dart exists with REST methods');

    final loggingInterceptorFile = File(
        path.join(projectDir, 'lib/core/network/logging_interceptor.dart'));
    if (!loggingInterceptorFile.existsSync()) {
      throw AssertionError('logging_interceptor.dart was not created!');
    }
    final loggingContent = loggingInterceptorFile.readAsStringSync();
    if (!loggingContent
            .contains('class LoggingInterceptor extends Interceptor') ||
        !loggingContent.contains('onRequest') ||
        !loggingContent.contains('onResponse') ||
        !loggingContent.contains('onError')) {
      throw AssertionError('LoggingInterceptor missing interceptor methods');
    }
    print(
        '  ✓ lib/core/network/logging_interceptor.dart exists with pretty logging');

    final exceptionsFile =
        File(path.join(projectDir, 'lib/core/error/exceptions.dart'));
    if (!exceptionsFile.existsSync()) {
      throw AssertionError('lib/core/error/exceptions.dart was not created!');
    }
    final exceptionsContent = exceptionsFile.readAsStringSync();
    if (!exceptionsContent.contains('class ServerException') ||
        !exceptionsContent.contains('class NetworkException') ||
        !exceptionsContent.contains('class AuthException')) {
      throw AssertionError('exceptions.dart missing typed exceptions');
    }
    print('  ✓ lib/core/error/exceptions.dart exists with typed exceptions');

    final networkInfoFile =
        File(path.join(projectDir, 'lib/core/network/network_info.dart'));
    if (!networkInfoFile.existsSync()) {
      throw AssertionError('network_info.dart was not created!');
    }
    print('  ✓ lib/core/network/network_info.dart exists');

    // Assert l10n files were created
    final l10nConfigFile = File(path.join(projectDir, 'l10n.yaml'));
    if (!l10nConfigFile.existsSync()) {
      throw AssertionError('l10n.yaml was not created!');
    }
    final enArbFile = File(path.join(projectDir, 'lib/l10n/app_en.arb'));
    final esArbFile = File(path.join(projectDir, 'lib/l10n/app_es.arb'));
    if (!enArbFile.existsSync() || !esArbFile.existsSync()) {
      throw AssertionError(
          'ARB translation files were not created in lib/l10n/');
    }
    print('  ✓ l10n.yaml and ARB translation files created in lib/l10n/');

    // Assert AppConstants, ApiEndpoints and AppBlocObserver
    final constantsFile =
        File(path.join(projectDir, 'lib/core/constants/app_constants.dart'));
    if (!constantsFile.existsSync()) {
      throw AssertionError('app_constants.dart was not created!');
    }
    final apiEndpointsFile =
        File(path.join(projectDir, 'lib/core/constants/api_endpoints.dart'));
    if (!apiEndpointsFile.existsSync()) {
      throw AssertionError('api_endpoints.dart was not created!');
    }
    final blocObserverFile =
        File(path.join(projectDir, 'lib/core/utils/app_bloc_observer.dart'));
    if (!blocObserverFile.existsSync()) {
      throw AssertionError('app_bloc_observer.dart was not created!');
    }
    final mainFile = File(path.join(projectDir, 'lib/main.dart'));
    if (!mainFile.readAsStringSync().contains('AppBlocObserver()')) {
      throw AssertionError('main.dart missing AppBlocObserver setup');
    }
    print(
        '  ✓ AppConstants and AppBlocObserver created and wired into main.dart');

    // Assert app.dart has MultiBlocProvider and localization delegates
    final appFile = File(path.join(projectDir, 'lib/app.dart'));
    final appContent = appFile.readAsStringSync();
    if (!appFile.existsSync() ||
        !appContent.contains('MultiBlocProvider') ||
        !appContent.contains('localizationsDelegates') ||
        !appContent.contains('supportedLocales')) {
      throw AssertionError(
          'app.dart missing MultiBlocProvider or localization delegates');
    }
    print('  ✓ lib/app.dart uses MultiBlocProvider and localization delegates');

    // Assert injection_container has services and home registrations
    final diFile = File(path.join(
        projectDir, 'lib/core/dependency_injection/injection_container.dart'));
    final diContent = diFile.readAsStringSync();
    if (!diContent.contains('ApiClient') || !diContent.contains('Dio')) {
      throw AssertionError(
          'Dio/ApiClient missing from injection_container.dart');
    }
    if (!diContent.contains('HomeBloc')) {
      throw AssertionError('HomeBloc missing from injection_container.dart');
    }
    if (!diContent.contains('GetHome')) {
      throw AssertionError('GetHome missing from injection_container.dart');
    }
    print(
        '  ✓ injection_container.dart contains Dio, ApiClient, and Home DI registrations');

    // Now test multi-word feature generation: user_profile
    print('Running blocy feature user_profile...');
    await runner.run(['feature', 'user_profile', '--project-dir', projectDir]);

    final userProfileUsecase = File(path.join(projectDir,
        'lib/features/user_profile/domain/usecases/get_user_profile.dart'));
    if (!userProfileUsecase.existsSync()) {
      throw AssertionError('get_user_profile.dart was not created!');
    }
    final userProfileUsecaseContent = userProfileUsecase.readAsStringSync();
    if (!userProfileUsecaseContent.contains(
        'class GetUserProfile extends UseCase<UserProfile, NoParams>')) {
      throw AssertionError(
          'GetUserProfile does not extend UseCase<UserProfile, NoParams>!\n$userProfileUsecaseContent');
    }
    print('  ✓ GetUserProfile extends UseCase<UserProfile, NoParams>');

    // Verify PascalCase and Freezed LSP pattern on entity, model, bloc, page
    final entityFile = File(path.join(projectDir,
        'lib/features/user_profile/domain/entities/user_profile.dart'));
    final entityContent = entityFile.readAsStringSync();
    if (!entityContent
            .contains('abstract class UserProfile extends Equatable') ||
        !entityContent.contains('const UserProfile();') ||
        !entityContent.contains('String get id;') ||
        !entityContent.contains('String get name;')) {
      throw AssertionError(
          'Entity should be an abstract class UserProfile with abstract getters');
    }
    print('  ✓ UserProfile entity is abstract with parameterless const constructor (LSP compliant)');

    final modelFile = File(path.join(projectDir,
        'lib/features/user_profile/data/models/user_profile_model.dart'));
    final modelContent = modelFile.readAsStringSync();
    if (!modelContent.contains('@freezed') ||
        !modelContent.contains(
            'class UserProfileModel extends UserProfile with _\$UserProfileModel') ||
        !modelContent.contains('const UserProfileModel._();') ||
        !modelContent.contains('part \'user_profile_model.freezed.dart\';') ||
        !modelContent.contains('part \'user_profile_model.g.dart\';') ||
        !modelContent.contains('_\$UserProfileModelFromJson(json)')) {
      throw AssertionError(
          'Model should be Freezed model extending UserProfile');
    }
    print(
        '  ✓ UserProfileModel is a Freezed model extending UserProfile (LSP compliant)');

    final blocFile = File(path.join(projectDir,
        'lib/features/user_profile/presentation/bloc/user_profile_bloc.dart'));
    if (!blocFile.readAsStringSync().contains(
        'class UserProfileBloc extends Bloc<UserProfileEvent, UserProfileState>')) {
      throw AssertionError('Bloc should be named UserProfileBloc');
    }

    final pageFile = File(path.join(projectDir,
        'lib/features/user_profile/presentation/pages/user_profile_page.dart'));
    final pageContent = pageFile.readAsStringSync();
    if (!pageContent
        .contains('class UserProfilePage extends StatelessWidget')) {
      throw AssertionError('Page should be named UserProfilePage');
    }
    if (!pageContent.contains('MultiBlocProvider') ||
        !pageContent.contains('sl<UserProfileBloc>()') ||
        !pageContent
            .contains('BlocBuilder<UserProfileBloc, UserProfileState>')) {
      throw AssertionError('Page should use MultiBlocProvider with GetIt (sl)');
    }
    print('  ✓ Page uses MultiBlocProvider with GetIt (sl)');

    // Verify Datasource uses ApiClient and Repository handles typed exceptions and returns Right(result)
    final datasourceFile = File(path.join(projectDir,
        'lib/features/user_profile/data/datasources/user_profile_datasource.dart'));
    if (!datasourceFile.readAsStringSync().contains('final ApiClient client')) {
      throw AssertionError('Datasource should inject ApiClient');
    }

    final repoImplFile = File(path.join(projectDir,
        'lib/features/user_profile/data/repositories/user_profile_repository_impl.dart'));
    final repoContent = repoImplFile.readAsStringSync();
    if (!repoContent.contains('ServerException') ||
        !repoContent.contains('NetworkException') ||
        !repoContent.contains('AuthException')) {
      throw AssertionError('Repository should handle typed exceptions');
    }
    if (!repoContent.contains('return Right(result);')) {
      throw AssertionError(
          'Repository implementation should return Right(result) directly since Model extends Entity');
    }
    print(
        '  ✓ Datasource uses ApiClient, Repository handles typed exceptions and returns Right(result) directly (LSP compliant)');

    // Verify DI container updated for user_profile
    final updatedDiContent = diFile.readAsStringSync();
    if (!updatedDiContent.contains('UserProfileBloc') ||
        !updatedDiContent.contains('GetUserProfile') ||
        !updatedDiContent.contains('UserProfileRepository') ||
        !updatedDiContent.contains('UserProfileDatasource')) {
      throw AssertionError(
          'UserProfile not registered properly in injection_container.dart');
    }
    print('  ✓ UserProfile registered in injection_container.dart');

    // Verify routes updated for user_profile
    final routesFile =
        File(path.join(projectDir, 'lib/routes/app_routes.dart'));
    if (!routesFile.readAsStringSync().contains('static const userProfile =')) {
      throw AssertionError('userProfile route missing from app_routes.dart');
    }

    final pagesFile = File(path.join(projectDir, 'lib/routes/app_pages.dart'));
    if (!pagesFile.readAsStringSync().contains('UserProfilePage()')) {
      throw AssertionError('UserProfilePage missing from app_pages.dart');
    }
    print('  ✓ Routes updated with userProfile and UserProfilePage');

    print('✅ InitCommand and FeatureCommand assertions passed!');
  } finally {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  }
}
