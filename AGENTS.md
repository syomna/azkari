# AGENTS.md

Flutter app (`azkar_app`) — Arabic-first (`ar-EG`), offline-capable Islamic companion (Azkar, Quran, Prayer Times, Qibla, Tasbeh).

## Structure

```
lib/
├── main.dart                      # entry: MultiProvider + notification tap routing
├── di/injection_container.dart    # get_it service locator (`sl`)
├── core/                          # app-wide: constants, enums, error (Failure),
│                                  # providers, services, theme, utils, widgets
├── features/<feature>/            # azkar, quran, surah, names_of_allah, qibla,
│   ├── domain/                    #   tasbeh, widget_guide
│   │   ├── entities/  repositories/ (abstract)  usecases/
│   ├── data/
│   │   ├── models/  datasources/  repositories/ (*RepositoryImpl)
│   └── presentation/
│       ├── pages/  providers/ (ChangeNotifier)  widgets/
├── pages/                         # legacy top-level pages (home, settings, splash…)
└── widgets/                       # legacy shared widgets
```

New code goes in `features/<feature>/`; `lib/pages/` and `lib/widgets/` are legacy and kept as-is.

## Don'ts

- Don't add packages to `pubspec.yaml` without asking me first.
- Don't modify `lib/pages/` or `lib/widgets/` unless the task explicitly says so.
- Never change the text of Azkar, Quran, or Names of Allah — not a letter or diacritic. If something looks wrong, ask me first.

## Dependency rules

- Layers depend inward only: `presentation → usecase → domain repository (abstract) → data impl → datasource`.
- `domain/` is pure Dart: no Flutter, no data-layer imports.
- Errors cross boundaries as `Either<Failure, T>` (dartz); `Failure` subclasses live in `lib/core/error/failures.dart`.
- Imports use `package:azkar_app/...` (not relative).

## Code size & reuse

- Files must not exceed 300 lines.
- A widget used in more than one place belongs in `core/widgets/` or `features/<feature>/presentation/widgets/`.

## Wiring

- **DI**: register everything in `lib/di/injection_container.dart` as lazy singletons, grouped by feature.
- **State**: `ChangeNotifier` providers take use cases via constructor; app-scoped ones are added to `MultiProvider` in `main.dart`, feature-local ones with `ChangeNotifierProvider.value`/`create` in the page.
- **Storage**: sqflite (custom azkar), SharedPreferences (preferences), assets JSON (base data).

## UI

- `flutter_screenutil`, design size 430×932 — use `.w/.h/.sp` via `initAppScreenUtil` (`core/utils/screen_util_config.dart`); never call bare `ScreenUtil.init`.
- Locale is fixed `ar-EG`; user-facing strings Arabic, dartdoc/comments English only.

## Checks

```sh
flutter analyze   # must be clean (flutter_lints + prefer_single_quotes, avoid_print, prefer_const_constructors, …)
flutter test      # tests mirror lib/ under test/; mocks via build_runner (.mocks.dart), fakes in test/helpers/
```

## Workflow

- Non-trivial change: read the related files, propose a plan, wait for my approval before writing code.
- Work through `docs/IMPLEMENTATION.md` one phase at a time.
- After each phase: run `flutter analyze` and `flutter test`, fix what fails, then mark the phase done in the implementation file.
- Stop after each phase and wait for me.

## Docs & commits

- `CHANGES.md` entry (Before/After/Why) required for behavior changes: new screens, prayer-time or Qibla calculation changes, stored data/schema changes, notification behavior changes. Small refactors and UI tweaks need no entry.
- Commit style: scoped imperative summary, e.g. `Quran: open tafsir on long-press`.
