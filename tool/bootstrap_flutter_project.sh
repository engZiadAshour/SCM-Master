#!/usr/bin/env bash
set -euo pipefail
command -v flutter >/dev/null || { echo 'Install Flutter stable and add flutter to PATH first.' >&2; exit 1; }
flutter create --platforms=android,ios,web .
flutter pub get
dart format .
flutter analyze --fatal-infos
