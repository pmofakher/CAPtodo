# CAPtodo

A Flutter application developed for Windows first, with scaffolds for macOS,
Linux, Android, and iOS.

See [CHANGELOG.md](CHANGELOG.md) for the Persian and English change history.

## Versioning

Versioning starts at `0.0.1+1` in `pubspec.yaml`. Every new commit increments the
patch version and build number once: `0.0.2+2`, `0.0.3+3`, and so on. Pushing the
same commit does not increment it again. Each version receives a Persian and
English changelog entry. See `AGENTS.md` for the repository workflow.

## Structure

- `windows/`: Windows runner and native integrations (C++).
- `macos/`: macOS runner and native integrations (Swift).
- `linux/`: Linux runner and native integrations (C++).
- `android/`: Android runner and native integrations (Kotlin).
- `ios/`: iOS runner and native integrations (Swift).
- `lib/`: shared Dart UI and application logic for all five platforms.
- `lib/main.dart`: shared entry point.
- `lib/app.dart`: application widget.
- `pubspec.yaml`: shared package dependencies and asset declarations.

Keep shared UI, models, storage logic, and services in `lib/`. Put native code
and platform configuration in the corresponding platform folder. All platform
folders use the shared Dart application; do not copy it between them. Prefer
plugins supporting all target platforms.

The current UI is a placeholder displaying the application name. Task management
and storage have not been implemented. Generated application identifiers use
`com.example.captodo`; select production identifiers before publishing.

## Development

Run from this directory with Flutter on PATH:

```sh
flutter pub get
flutter run -d windows
flutter analyze
```

Build Windows with `flutter build windows`. Distribute the complete release
bundle, including its DLLs and data directory.

Build Windows on Windows, Linux on Linux, and macOS/iOS on macOS with Xcode.
Android needs the Android SDK. Platform scaffolds do not imply that each target
has been built or tested.
