---
name: new-feature
description: Add a new feature module under lib/features/. Use when creating a new module — folder layout, domain/data/presentation files, DI registration, provider + page wiring, tests, and the analyze/test gate.
---

# New feature

Base everything on `lib/features/azkar/` — the canonical full-stack feature.

## 1. Folder structure

```
lib/features/<name>/
├── domain/
│   ├── entities/<name>_entity.dart
│   ├── repositories/<name>_repository.dart        # abstract
│   └── usecases/<verb>_<name>_usecase.dart
├── data/
│   ├── models/<name>_model.dart
│   ├── datasources/<name>_local_data_source.dart       # abstract
│   ├── datasources/<name>_local_data_source_impl.dart
│   └── repositories/<name>_repository_impl.dart
└── presentation/
    ├── pages/  providers/  widgets/
```

## 2. Domain (pure Dart — no Flutter imports)

- Entity: extends `Equatable`, `const` ctor with `required` fields, `props` — copy `domain/entities/zekr_entity.dart`.
- Abstract repository: one `Future<Either<Failure, T>>` method per operation — copy `domain/repositories/azkar_repository.dart`.
- UseCase: plain class, repo as `final` field, `{required this.x}` ctor, `call()` returning the repo's `Either` directly — copy `domain/usecases/get_azkar_usecase.dart`. Always spell it `UseCase`.

## 3. Data

- Model: hand-written (no codegen), `extends <Entity>` with `super.` params, `factory fromJson` + `toJson` — copy `data/models/azkar_model.dart`.
- Datasource: abstract + impl. Impl wraps every call in try/catch: `Left(JsonParsingFailure | DatabaseFailure | NetworkFailure …)` on error, `Right(...)` on success — copy `data/datasources/azkar_local_data_source_impl.dart`. Back it with `rootBundle` JSON, `DatabaseHelper` (sqflite), `SharedPreferences`, or `Dio`.
- RepositoryImpl: `extends <AbstractRepo>`, datasource injected via constructor, retype models into the entity-typed `Right` — copy `data/repositories/azkar_repository_impl.dart`.
- If the datasource reads a new asset JSON, declare it under `assets:` in `pubspec.yaml` (no new packages).

## 4. DI registration — `lib/di/injection_container.dart`

Per feature, in order: datasource (`registerLazySingleton`, concrete class) → repository (typed as the **abstract** class) → each use case. Group registrations under a `// <Feature>` comment.

## 5. Provider + page wiring

- Provider: `extends ChangeNotifier`; use cases as `required` named ctor params; private state + getters; `result.fold(...)` sets state then `notifyListeners()` — copy `presentation/providers/azkar_provider.dart`.
- Register every app-scoped provider as `ChangeNotifierProvider` in the `MultiProvider` in `lib/main.dart` (do **not** register providers in `injection_container.dart`).
- Page: `context.watch<X>()` or `Consumer<X>` to rebuild, `context.read<X>()` for actions.

## 6. Tests (mirror `lib/` under `test/`)

- Repository test: declare `@GenerateMocks([...])` at the top (copy `test/features/quran/data/repositories/quran_repository_impl_test.dart`), run `dart run build_runner build --delete-conflicting-outputs`, import `xxx_test.mocks.dart`. Then `when/verify/verifyNoMoreInteractions`, success → `Right`, failure → `Left` — same assertions as `test/features/azkar/data/repositories/azkar_repository_impl_test.dart`.
- Provider test: hand-written in-memory fake repo (copy `_MemoryAzkarRepository` in `test/features/azkar/presentation/providers/azkar_provider_test.dart`); prefs-backed providers use `SharedPreferences.setMockInitialValues` + a real prefs instance (copy `favorites_provider_test.dart`).

## 7. Gate and wrap-up

flutter analyze   # must be clean
flutter test      # must be green

Then add a `CHANGES.md` entry (Before/After/Why) for the new feature.

If any file referenced above doesn't exist anymore, find the closest equivalent and tell me instead of guessing.