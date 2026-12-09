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

# iOS: Mindestversion 15.0 (benötigt von audioplayers). Vorhandene platform-Zeilen werden ersetzt.
if [ -f ios/Podfile ]; then
  sed -i.bak -E '/^ *#? *platform :ios/d' ios/Podfile
  { echo "platform :ios, '15.0'"; cat ios/Podfile; } > ios/Podfile.new && mv ios/Podfile.new ios/Podfile
  rm -f ios/Podfile.bak
  grep -n "platform :ios" ios/Podfile || true
fi
if [ -f ios/Runner.xcodeproj/project.pbxproj ]; then
  sed -i.bak -E 's/IPHONEOS_DEPLOYMENT_TARGET = [0-9.]+;/IPHONEOS_DEPLOYMENT_TARGET = 15.0;/g' ios/Runner.xcodeproj/project.pbxproj
  rm -f ios/Runner.xcodeproj/project.pbxproj.bak
fi
