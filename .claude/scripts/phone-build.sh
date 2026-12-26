#!/bin/bash
# Builds the app for the owner's iPhone, always with the same settings, so that two timings can be
# compared (P-DEV-3, docs/mistakes.md): a Debug build, which has the Timing check, with every
# optimization of the Release build. It installs nothing.
#
# Usage: .claude/scripts/phone-build.sh <build number> [folder for the build]
set -euo pipefail
number="${1:?usage: phone-build.sh <build number> [folder for the build]}"
folder="${2:-.build/DerivedData}"
xcodebuild -project PronunciationDict.xcodeproj -scheme PronunciationDict -configuration Debug \
  -destination 'generic/platform=iOS' -derivedDataPath "$folder" \
  CURRENT_PROJECT_VERSION="$number" SWIFT_OPTIMIZATION_LEVEL=-O \
  SWIFT_COMPILATION_MODE=wholemodule GCC_OPTIMIZATION_LEVEL=s -quiet build >&2
app="$folder/Build/Products/Debug-iphoneos/PronunciationDict.app"
[ "$(plutil -extract CFBundleVersion raw "$app/Info.plist")" = "$number" ]
echo "$app"
echo "Install: xcrun devicectl device install app --device <UDID> $app"
