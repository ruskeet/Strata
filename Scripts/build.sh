#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
xcodebuild -project Strata.xcodeproj -scheme Strata -configuration Release \
  -destination 'generic/platform=macOS' -derivedDataPath "$PWD/.build" \
  CONFIGURATION_BUILD_DIR="$PWD/dist" build
codesign --verify --strict dist/Strata.app
