#!/usr/bin/env bash
# Erzeugt die nativen Plattformordner android/ und ios/, falls sie fehlen.
# Die eigenen Dateien (lib/, assets/, pubspec.yaml) bleiben unverändert.
set -euo pipefail

if [ -d android ] && [ -d ios ]; then
  echo "Plattformordner sind bereits vorhanden."
  exit 0
fi

TMP_DIR="$(mktemp -d)"
flutter create \
  --project-name tiermon \
  --org com.waci3000 \
  --platforms=android,ios \
  "$TMP_DIR/app" >/dev/null

[ -d android ] || cp -R "$TMP_DIR/app/android" ./android
[ -d ios ] || cp -R "$TMP_DIR/app/ios" ./ios
rm -rf "$TMP_DIR"
echo "Plattformordner erzeugt."
