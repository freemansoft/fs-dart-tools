# fs-dart-tools

Pure Dart libraries in `packages/`: `graphs` (package `fs_graphs`) and `network`.
Each package is its own Dart project with its own `pubspec.yaml`; there is no workspace root pubspec.

## Toolchain

- The SDK is pinned with FVM in `.fvmrc` to Flutter 3.50.3, which bundles Dart 3.14.3.
- Always run tools through FVM: `fvm dart ...` and `fvm flutter ...`. Never call a bare
  `dart` or `flutter`; the one on PATH may be a different version.
- If the pinned SDK is missing, run `fvm install` from the repository root.
- Packages require `sdk: ^3.14.0`. Do not lower it, and raise it in every package together.

## Common commands

Run from inside a package directory (`packages/graphs` or `packages/network`):

```bash
fvm dart pub get
fvm dart format .
fvm dart analyze
fvm dart test
```

## Conventions

- Code is formatted with `fvm dart format .`; CI fails on unformatted files.
- Lints come from `very_good_analysis`; `fvm dart analyze` must report no issues.
  CI (`.github/workflows/ci.yml`) runs `dart format --set-exit-if-changed`,
  `dart analyze --fatal-infos` and `dart test`
  for every package, using the Flutter version from `.fvmrc`. Add new packages
  to its matrix.
- Every public API is documented (`public_member_api_docs` is on in `graphs`).
- `pubspec.lock` is not committed for these library packages.
- Record user-visible changes in the package's `CHANGELOG.md`, and bump the package
  `version` in `pubspec.yaml` following semver (raising the minimum SDK is a major bump).
