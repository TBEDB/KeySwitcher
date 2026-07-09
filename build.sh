#!/bin/bash
# KeySwitcher 빌드 스크립트 — .app 번들을 build/ 아래에 생성한다.
set -euo pipefail
cd "$(dirname "$0")"

APP="build/KeySwitcher.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Info.plist "$APP/Contents/"
cp AppIcon.icns "$APP/Contents/Resources/"

swiftc -O -swift-version 5 -o "$APP/Contents/MacOS/KeySwitcher" Sources/main.swift Sources/Settings.swift Sources/Localization.swift
codesign --force --sign - "$APP"

echo "빌드 완료: $(pwd)/$APP"
echo "실행:      open \"$(pwd)/$APP\""
