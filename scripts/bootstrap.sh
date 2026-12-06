#!/usr/bin/env bash
# Erzeugt die nativen Plattformordner android/ und ios/, falls sie fehlen,
# und setzt die Mindestversion für Android (benötigt von shared_preferences).
set -euo pipefail

if [ ! -d android ] || [ ! -d ios ]; then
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
else
  echo "Plattformordner sind bereits vorhanden."
fi

# Android: minSdk auf 23 anheben (Kotlin-DSL und Groovy-DSL).
for f in android/app/build.gradle.kts android/app/build.gradle; do
  [ -f "$f" ] || continue
  sed -i.bak -E \
    -e 's/minSdk = flutter\.minSdkVersion/minSdk = 23/' \
    -e 's/minSdkVersion flutter\.minSdkVersion/minSdkVersion 23/' \
    "$f"
  rm -f "$f.bak"
  echo "minSdk in $f gesetzt:"
  grep -n "minSdk" "$f" || true
done

# iOS: Plattformversion explizit setzen (Podfile-Kommentar aktivieren).
if [ -f ios/Podfile ]; then
  sed -i.bak -E "s/^# *platform :ios, .*/platform :ios, '13.0'/" ios/Podfile
  rm -f ios/Podfile.bak
  grep -n "platform :ios" ios/Podfile || true
fi
