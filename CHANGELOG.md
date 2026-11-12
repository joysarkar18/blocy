## 1.0.0

- Initial version.

## 1.0.1

- Update of code generation.

## 1.0.2

- Devide the main file into two parts for better seperation

## 1.0.3

- Update of code generation.

## 1.0.4

- Update of code generation.

## 1.0.5

- Update of code generation.

## 1.0.6

- Update of code generation.

## 1.0.7

- Update of code generation.

## 1.0.8

- Update of code generation.

## 1.0.18

- Fix: Correctly interpolate package imports into generated `test/widget_test.dart`.

## 1.0.17

- Fix: Prevent `nested.dart` assertion failure (`Failed assertion: children.isNotEmpty`) when launching fresh apps by only wrapping `MaterialApp.router` with `MultiBlocProvider` when global providers are defined.
- Fix: Generate out-of-the-box working `test/widget_test.dart` with DI initialization and app smoke test.

## 1.0.16

## 1.0.15

- Feat: Automatically generate `lib/core/constants/api_endpoints.dart` with default `baseUrl` during initialization.
- Feat: Register `Dio` in `injection_container.dart` with default `BaseOptions` (configured with `ApiEndpoints.baseUrl`, timeouts, and standard headers).
- Fix: Ensure `ApiClient` applies `baseUrl` if supplied to constructor and safely falls back to standard timeouts and headers.
- Feat: In `ApiClient`, ensure endpoints starting with `http://` or `https://` are treated as standalone full URLs, allowing multi-host requests while ignoring `baseUrl`.
- Fix: Avoid duplicate `LoggingInterceptor` registration in `ApiClient`.

## 1.0.14

- Fix: Use `CardThemeData` instead of `CardTheme` in `AppTheme` to comply with Flutter 3.27+ `ThemeData.cardTheme` parameter type.
- Fix: Rename type parameter `UseCase<Type, Params>` to `UseCase<T, Params>` to comply with `avoid_types_as_parameter_names` lint.

## 1.0.13

- Fix: Resolve relative paths with `path.canonicalize(path.absolute(basePath))` in `getPackageName` so target package names are correctly discovered instead of falling back to `'app'`.
- Fix: Mark Freezed models extending domain entities as `abstract class <Feature>Model` for Freezed 3+ compatibility.
- Fix: Upgrade injected code generation dependencies to `freezed_annotation: ^3.0.0`, `freezed: ^3.0.0`, `build_runner: ^2.4.15`, and `json_serializable: ^6.9.4` to prevent analyzer AST crashes (`Missing implementation of visitDotShorthandPropertyAccess`) on modern Dart/Flutter SDKs.
- Fix: Clean up test imports in `widget_test.dart` to use `package:<packageName>/app.dart` instead of relative imports.

## 1.0.12

- Fix: Broaden `intl` dependency constraint to `>=0.19.0 <1.0.0` to prevent version solving conflicts with `flutter_localizations` on Flutter 3.27+ / Dart 3.13+.
- Fix: Preserve existing `intl` version if already declared in target project `pubspec.yaml`.

## 1.0.11

- Added Freezed with SOLID Liskov Substitution Principle (LSP) compliance:
  - Entities generated as `abstract class <Feature> extends Equatable` with parameterless const constructor and abstract getters.
  - Models generated with `@freezed` extending the domain entity (`class <Feature>Model extends <Feature> with _$<Feature>Model`).
  - Repository implementation directly returns Model as Entity (`return Right(result)`) without manual `.toEntity()` mapping.
  - Automatically adds `freezed_annotation`, `json_annotation` to `dependencies` and `build_runner`, `freezed`, `json_serializable` to `dev_dependencies`.
- Improved package name discovery by walking up the directory tree to find `pubspec.yaml`, preventing issues with paths containing `lib`.

## 1.0.10

- Added comprehensive localization (l10n) setup: `l10n.yaml`, `lib/l10n/` with `app_en.arb` and `app_es.arb`, `flutter_localizations`, `intl`, and `generate: true`.
- Added `AppBlocObserver` in `lib/core/utils/app_bloc_observer.dart` and wired it into `main.dart` for global state transition logging.
- Added `AppConstants` in `lib/core/constants/app_constants.dart`.
- Added `flutter_assets` configuration to `pubspec.yaml` on project initialization.
- Auto-created asset folders (`assets/icons/`, `assets/animations/`, `assets/images/`, `assets/audios/`) with `.gitkeep` and `lib/generated/assets.dart`.
- Auto-registered assets under `flutter:` in `pubspec.yaml`.
- Added MultiBlocProvider at app and feature page levels, using GetIt (`sl`) to provide BLoC dependencies.
- Added `NetworkInfo` interface in `lib/core/network/network_info.dart`.
- Added robust `ApiClient` using `Dio` with full REST support (`get`, `post`, `put`, `patch`, `delete`).
- Added beautiful console `LoggingInterceptor` with boxed formatting, JSON indentation, request/response tracking, and emojis.
- Added comprehensive network and error handling with `AppException` hierarchy (`ServerException`, `NetworkException`, `AuthException`, `ValidationException`) and `NetworkExceptions` Dio error mapper.
- Updated datasources to inject `ApiClient` and repositories to catch typed exceptions and return typed `Failure`s.
- Added `dio: ^5.4.0` to auto-injected project dependencies.
- Added base `UseCase<Type, Params>` interface and `NoParams` in `lib/core/usecase/usecase.dart`.
- Generated feature use cases now extend the base `UseCase` interface.
- Added comprehensive `AppColors` class with 35+ basic and theme colors divided into bright and dark themes with static getters.
- Implemented full Material 3 light and dark theme configurations in `AppTheme` using `AppColors`.
- Added automatic Dependency Injection wiring into `lib/core/dependency_injection/injection_container.dart`.
- Added robust PascalCase, camelCase, and snake_case formatting for multi-word feature names (e.g. `user_profile`).
- Added comprehensive unit and integration test suite in `test/blocy_test.dart`.

## 1.0.9

- Updated Documentation
