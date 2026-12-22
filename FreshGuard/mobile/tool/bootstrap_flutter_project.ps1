$ErrorActionPreference = 'Stop'
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw 'Flutter SDK is not installed or flutter is not on PATH. Install Flutter stable, then rerun this script.'
}
flutter create --platforms=android,ios,web .
if ($LASTEXITCODE -ne 0) { throw 'flutter create failed.' }
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed.' }
dart format .
if ($LASTEXITCODE -ne 0) { throw 'dart format failed.' }
flutter analyze --fatal-infos
if ($LASTEXITCODE -ne 0) { throw 'flutter analyze failed. Fix diagnostics before running.' }
