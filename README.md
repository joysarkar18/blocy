# BlocY CLI 🚀

**BlocY** is a modern, production-grade CLI tool that scaffolds and scales Flutter applications using **Clean Architecture** and **BLoC (Business Logic Component)**. It automates boilerplate setup, enforces SOLID design principles, and integrates essential development tools (Freezed, Dio REST client with pretty logging, Material 3 theming, GetIt dependency injection, asset management, and localization).

---

## Table of Contents

- [Features](#features)
- [Installation](#installation)
- [CLI Commands](#cli-commands)
  - [`blocy init`](#blocy-init)
  - [`blocy feature <name>`](#blocy-feature-name)
  - [Command Options & Flags](#command-options--flags)
- [Post-Generation Workflow Commands](#post-generation-workflow-commands)
- [Architecture & Design Principles](#architecture--design-principles)
  - [SOLID Liskov Substitution Principle (LSP) with Freezed](#solid-liskov-substitution-principle-lsp-with-freezed)
  - [UseCase Base Interface](#usecase-base-interface)
  - [Networking & Pretty Logging Interceptor](#networking--pretty-logging-interceptor)
  - [MultiBlocProvider & Dependency Injection](#multiblocprovider--dependency-injection)
  - [Colors & Material 3 Theming](#colors--material-3-theming)
  - [Asset Scaffolding](#asset-scaffolding)
  - [Internationalization (l10n)](#internationalization-l10n)
- [Project Structure](#project-structure)
- [Dependencies](#dependencies)
- [Example Usage](#example-usage)
- [License](#license)

---

## Features

- 🚀 **Instant Scaffolding**: Turn any new or existing Flutter project into a Clean Architecture codebase in seconds.
- 📐 **SOLID Liskov Substitution (LSP)**: Freezed models directly extend abstract domain entities, removing tedious `.toEntity()` mapping.
- 🧱 **Clean Architecture Layers**: Strict separation across Presentation, Domain, and Data layers.
- 🌐 **Robust Dio ApiClient**: Complete REST suite (`GET`, `POST`, `PUT`, `PATCH`, `DELETE`) with pretty console logging, JSON formatting, and typed exception mapping.
- 🎨 **AppColors & Material 3 AppTheme**: 35+ accessible color tokens split into bright/dark palettes with Material 3 light and dark themes.
- 🧩 **MultiBlocProvider + GetIt (sl)**: Scalable state provision at both the global app level and feature page level.
- 📁 **Asset Management**: Automatic folder setup (`icons/`, `animations/`, `images/`, `audios/`) with `flutter_assets` configuration.
- 🌍 **Built-in Localization (l10n)**: Pre-configured `l10n.yaml`, ARB files (`app_en.arb`, `app_es.arb`), and context extensions.
- 🧭 **Declarative Routing**: Pre-wired `go_router` pages and routes with automatic registration.

---

## Installation

Install BlocY globally using Dart:

```bash
dart pub global activate blocy
```

Ensure your global pub cache bin directory is added to your system's `PATH`.

---

## CLI Commands

### Overview

| Command | Description | Example |
|---|---|---|
| `blocy init` | Initializes Clean Architecture in a Flutter project | `blocy init` |
| `blocy feature <name>` | Generates a complete feature module | `blocy feature user_profile` |
| `blocy --help` | Displays help and available commands | `blocy --help` |

---

### `blocy init`

Initializes Clean Architecture in your Flutter project:

```bash
blocy init
```

#### What it does:
1. **Configures `pubspec.yaml`**:
   - Injects runtime dependencies: `bloc`, `flutter_bloc`, `go_router`, `dartz`, `get_it`, `equatable`, `dio`, `intl`, `freezed_annotation`, `json_annotation`, `flutter_localizations`.
   - Injects dev dependencies: `build_runner`, `freezed`, `json_serializable`.
   - Configures `flutter_assets` and enables code generation (`flutter.generate: true`).
2. **Generates Core Infrastructure**:
   - `lib/core/usecase/usecase.dart`: Base `UseCase<Type, Params>` interface and `NoParams`.
   - `lib/core/network/`: `ApiClient` with Dio, `LoggingInterceptor`, `NetworkExceptions`, and `NetworkInfo`.
   - `lib/core/error/`: `AppException` hierarchy (`ServerException`, `NetworkException`, `AuthException`, `ValidationException`) and `Failure` hierarchy.
   - `lib/core/themes/`: `AppColors` (~35 static colors, bright/dark separation) and Material 3 `AppTheme` (`lightTheme`, `darkTheme`).
   - `lib/core/dependency_injection/injection_container.dart`: Service locator (`sl`) setup using `GetIt`.
   - `lib/core/utils/app_bloc_observer.dart`: Global BLoC state change observer.
   - `lib/core/constants/app_constants.dart`: App-wide constants.
3. **Scaffolds Assets & Localization**:
   - Creates `assets/icons/`, `assets/animations/`, `assets/images/`, and `assets/audios/` with `.gitkeep`.
   - Generates `lib/generated/assets.dart`.
   - Configures `l10n.yaml`, `lib/l10n/app_en.arb`, `lib/l10n/app_es.arb`, and `lib/core/utils/l10n_extensions.dart`.
4. **Scaffolds App & Routing**:
   - Updates `main.dart` with `AppBlocObserver` and dependency injection initialization (`di.init()`).
   - Creates `lib/app.dart` with `MultiBlocProvider`, dark/light themes, and localization delegates.
   - Creates `lib/routes/app_routes.dart` and `lib/routes/app_pages.dart` (`go_router`).
5. **Creates Default Feature**:
   - Automatically generates the `home` feature as a ready-to-run template.

---

### `blocy feature <name>`

Generates a complete, production-ready feature with all Clean Architecture layers:

```bash
# Supports snake_case, PascalCase, kebab-case, or spaced names
blocy feature user_profile
blocy feature UserProfile
blocy feature user-profile
```

#### What it generates:
- **Presentation Layer**:
  - `presentation/bloc/<name>_bloc.dart`: BLoC class with usecase dependency.
  - `presentation/bloc/<name>_event.dart`: Sealed event hierarchy extending `Equatable`.
  - `presentation/bloc/<name>_state.dart`: Sealed state hierarchy extending `Equatable`.
  - `presentation/pages/<name>_page.dart`: Split `<Name>Page` (with `MultiBlocProvider` providing `sl<<Name>Bloc>()`) and `<Name>View`.
  - `presentation/widgets/`: Dedicated directory for feature-specific UI widgets.
- **Domain Layer**:
  - `domain/entities/<name>.dart`: Abstract entity extending `Equatable` with a parameterless constructor and abstract property getters.
  - `domain/repositories/<name>_repository.dart`: Repository interface returning `Future<Either<Failure, <Name>>>`.
  - `domain/usecases/get_<name>.dart`: Use case implementing `UseCase<<Name>, NoParams>`.
- **Data Layer**:
  - `data/models/<name>_model.dart`: Freezed model extending the domain entity with `fromJson` / `toJson` serialization.
  - `data/datasources/<name>_datasource.dart`: Data source injecting `ApiClient`.
  - `data/repositories/<name>_repository_impl.dart`: Repository implementation catching typed `AppException`s and directly returning the model as an entity (LSP).
- **Auto-Wiring**:
  - Automatically registers Bloc, UseCase, Repository, and DataSource in `lib/core/dependency_injection/injection_container.dart`.
  - Automatically registers new route constant in `lib/routes/app_routes.dart`.
  - Automatically registers new `GoRoute` in `lib/routes/app_pages.dart`.

---

### Command Options & Flags

Both `init` and `feature` support the project directory flag:

```bash
# Target a specific Flutter project directory
blocy init --project-dir /path/to/my_flutter_app
blocy feature authentication -p /path/to/my_flutter_app

# View help
blocy --help
blocy init --help
blocy feature --help
```

| Flag | Shorthand | Description | Default |
|---|---|---|---|
| `--project-dir` | `-p` | Path to the target Flutter project directory | `.` (current directory) |
| `--help` | `-h` | Print command usage information | — |

---

## Post-Generation Workflow Commands

After running `blocy init` or `blocy feature`, execute the following standard Flutter/Dart commands in your project:

### 1. Install Dependencies
```bash
flutter pub get
```

### 2. Generate Freezed & JSON Serialization Code
BlocY generates Freezed model annotations (`part '<name>_model.freezed.dart';` and `part '<name>_model.g.dart';`). Run `build_runner` to generate the implementation files:

```bash
# Run one-off code generation
dart run build_runner build --delete-conflicting-outputs

# Or run in watch mode during development
dart run build_runner watch --delete-conflicting-outputs
```

### 3. Generate Localization Files
If Flutter code generation is enabled, `flutter pub get` or `flutter run` will generate localization automatically. You can also generate them explicitly:

```bash
flutter gen-l10n
```

---

## Architecture & Design Principles

```
                  ┌──────────────────────────────────────────────┐
                  │              PRESENTATION LAYER              │
                  │   <Feature>Page (MultiBlocProvider with sl)  │
                  │              <Feature>Bloc                   │
                  └──────────────────────┬───────────────────────┘
                                         │ calls
                                         ▼
                  ┌──────────────────────────────────────────────┐
                  │                 DOMAIN LAYER                 │
                  │        UseCase<Entity, Params>               │
                  │        abstract class Entity (Equatable)     │
                  │        abstract class Repository             │
                  └──────────────────────▲───────────────────────┘
                                         │ implements / returns
                                         │
                  ┌──────────────────────┴───────────────────────┐
                  │                  DATA LAYER                  │
                  │  RepositoryImpl (Catches typed exceptions)   │
                  │  Model extends Entity (Freezed + LSP)        │
                  │  DataSourceImpl (ApiClient with Dio)         │
                  └──────────────────────────────────────────────┘
```

### SOLID Liskov Substitution Principle (LSP) with Freezed

In Clean Architecture, domain entities should remain free of third-party serialization logic, while data models represent transfer objects. BlocY implements the **Liskov Substitution Principle**:

1. The domain entity is declared as an abstract class:
   ```dart
   abstract class UserProfile extends Equatable {
     const UserProfile();

     String get id;
     String get name;

     @override
     List<Object?> get props => [id, name];
   }
   ```
2. The data model extends the entity via Freezed:
   ```dart
   @freezed
   class UserProfileModel extends UserProfile with _$UserProfileModel {
     const UserProfileModel._();

     const factory UserProfileModel({
       required String id,
       required String name,
     }) = _UserProfileModel;

     factory UserProfileModel.fromJson(Map<String, dynamic> json) =>
         _$UserProfileModelFromJson(json);
   }
   ```
3. Because `UserProfileModel` **is an instance of** `UserProfile`, the repository implementation can return `Right(result)` directly without redundant `.toEntity()` conversions.

---

### UseCase Base Interface

All use cases follow the Command pattern through the core interface:

```dart
abstract class UseCase<Type, Params> {
  Future<Either<Failure, Type>> call(Params params);
}
```

When a use case does not require parameters, use `const NoParams()`:

```dart
class GetUserProfile extends UseCase<UserProfile, NoParams> {
  final UserProfileRepository repository;

  GetUserProfile(this.repository);

  @override
  Future<Either<Failure, UserProfile>> call(NoParams params) async {
    return await repository.getUserProfile();
  }
}
```

---

### Networking & Pretty Logging Interceptor

`ApiClient` wraps Dio with:
- Standard REST methods: `get()`, `post()`, `put()`, `patch()`, and `delete()`.
- Beautiful formatted console logging (`LoggingInterceptor`) with boxed ASCII headers, HTTP status emojis (✅, ⚠️, ❌), query parameters, and indented JSON body logs.
- Centralized error conversion via `NetworkExceptions.fromDioError()` mapping into typed `AppException`s (`ServerException`, `NetworkException`, `AuthException`, `ValidationException`).

---

### MultiBlocProvider & Dependency Injection

- **Global Level (`lib/app.dart`)**: Uses `MultiBlocProvider` to host application-wide blocs (e.g. `AuthBloc`, `ThemeBloc`).
- **Feature Level (`lib/features/<name>/presentation/pages/<name>_page.dart`)**:
  ```dart
  class UserProfilePage extends StatelessWidget {
    const UserProfilePage({super.key});

    @override
    Widget build(BuildContext context) {
      return MultiBlocProvider(
        providers: [
          BlocProvider<UserProfileBloc>(
            create: (context) => sl<UserProfileBloc>(),
          ),
        ],
        child: const UserProfileView(),
      );
    }
  }
  ```
- **Automatic Registration**: `blocy feature` automatically registers dependencies in `lib/core/dependency_injection/injection_container.dart` with lazy singletons and factories.

---

### Colors & Material 3 Theming

`AppColors` provides 35+ curated color tokens organized into `AppColors.light` and `AppColors.dark` theme palettes:
- Direct static getters: `AppColors.primary`, `AppColors.secondary`, `AppColors.surface`, `AppColors.error`, etc.
- Complete Material 3 themes in `AppTheme.lightTheme` and `AppTheme.darkTheme`.
- Seamless system theme mode switching pre-configured in `MaterialApp.router`.

---

### Asset Scaffolding

- Folders created: `assets/icons/`, `assets/animations/`, `assets/images/`, `assets/audios/` with `.gitkeep`.
- Pre-configured `flutter_assets` configuration in `pubspec.yaml` pointing to `lib/generated/assets.dart`.
- Auto-declared under Flutter's asset manifest.

---

### Internationalization (l10n)

- Ready-to-use `l10n.yaml` with `output-localization-file: app_localizations.dart`.
- Pre-populated `lib/l10n/app_en.arb` and `lib/l10n/app_es.arb`.
- Helper extension `context.l10n` in `lib/core/utils/l10n_extensions.dart`.
- `GlobalMaterialLocalizations`, `GlobalWidgetsLocalizations`, and `GlobalCupertinoLocalizations` delegates wired into `app.dart`.

---

## Project Structure

```
my_app/
├── assets/
│   ├── animations/
│   ├── audios/
│   ├── icons/
│   └── images/
├── lib/
│   ├── core/
│   │   ├── constants/
│   │   │   └── app_constants.dart
│   │   ├── dependency_injection/
│   │   │   └── injection_container.dart
│   │   ├── error/
│   │   │   ├── exceptions.dart
│   │   │   └── failures.dart
│   │   ├── network/
│   │   │   ├── api_client.dart
│   │   │   ├── api_exceptions.dart
│   │   │   ├── logging_interceptor.dart
│   │   │   └── network_info.dart
│   │   ├── themes/
│   │   │   ├── app_colors.dart
│   │   │   └── app_theme.dart
│   │   ├── usecase/
│   │   │   └── usecase.dart
│   │   └── utils/
│   │       ├── app_bloc_observer.dart
│   │       └── l10n_extensions.dart
│   ├── features/
│   │   ├── home/                     # Default generated feature
│   │   └── user_profile/             # Example feature
│   │       ├── data/
│   │       │   ├── datasources/
│   │       │   │   └── user_profile_datasource.dart
│   │       │   ├── models/
│   │       │   │   └── user_profile_model.dart (Freezed + LSP)
│   │       │   └── repositories/
│   │       │       └── user_profile_repository_impl.dart
│   │       ├── domain/
│   │       │   ├── entities/
│   │       │   │   └── user_profile.dart (Abstract Entity)
│   │       │   ├── repositories/
│   │       │   │   └── user_profile_repository.dart
│   │       │   └── usecases/
│   │       │       └── get_user_profile.dart
│   │       └── presentation/
│   │           ├── bloc/
│   │           │   ├── user_profile_bloc.dart
│   │           │   ├── user_profile_event.dart
│   │           │   └── user_profile_state.dart
│   │           ├── pages/
│   │           │   └── user_profile_page.dart
│   │           └── widgets/
│   ├── generated/
│   │   └── assets.dart               # Generated asset constants
│   ├── l10n/
│   │   ├── app_en.arb
│   │   └── app_es.arb
│   ├── routes/
│   │   ├── app_pages.dart
│   │   └── app_routes.dart
│   ├── app.dart                      # MultiBlocProvider & MaterialApp.router
│   └── main.dart                     # Entry point & observer initialization
├── l10n.yaml
└── pubspec.yaml
```

---

## Dependencies

BlocY automatically manages the following dependencies:

### `dependencies`:
- `bloc`: ^8.1.2 — Core BLoC state management
- `flutter_bloc`: ^8.1.3 — Flutter widgets for BLoC
- `go_router`: ^10.1.2 — Declarative routing
- `dartz`: ^0.10.1 — Functional programming (`Either<Failure, Type>`)
- `get_it`: ^7.6.0 — Dependency injection service locator
- `equatable`: ^2.0.5 — Value equality comparison
- `dio`: ^5.4.0 — Powerful HTTP networking client
- `intl`: `>=0.19.0 <1.0.0` — Internationalization & formatting
- `freezed_annotation`: ^2.4.4 — Annotations for immutable Freezed models
- `json_annotation`: ^4.9.0 — Annotations for JSON serialization
- `flutter_localizations` (from Flutter SDK)

### `dev_dependencies`:
- `build_runner`: ^2.4.9 — Code generation tool
- `freezed`: ^2.5.2 — Code generator for immutable data classes
- `json_serializable`: ^6.8.0 — Code generator for JSON converters

---

## Example Usage

### 1. Initialize a new Flutter project
```bash
# Create a standard Flutter app
flutter create my_awesome_app
cd my_awesome_app

# Initialize BlocY Clean Architecture
blocy init
```

### 2. Add features
```bash
# Add an authentication feature
blocy feature authentication

# Add a products feature
blocy feature products
```

### 3. Generate models & run the app
```bash
# Get dependencies
flutter pub get

# Generate Freezed models
dart run build_runner build --delete-conflicting-outputs

# Launch your Flutter app
flutter run
```

---

## Contributing

Contributions, issues, and feature requests are welcome! Feel free to check the [issues page](https://github.com/joysarkar18/blocy/issues).

---

## License

This project is licensed under the [MIT](LICENSE) License.
