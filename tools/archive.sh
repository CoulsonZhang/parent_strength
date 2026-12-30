#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
case "${1:-unsigned}" in
    unsigned) options=(CODE_SIGNING_ALLOWED=NO) ;;
    signed) options=(-allowProvisioningUpdates "DEVELOPMENT_TEAM=${TEAM_ID:?Set TEAM_ID}") ;;
    *) echo "usage: $0 [unsigned|signed]" >&2; exit 2 ;;
esac
build=${BUILD_NUMBER:-1}
[[ $build =~ ^[1-9][0-9]*$ ]] || { echo "Expected positive integer BUILD_NUMBER" >&2; exit 2; }
exec xcodebuild -project design/ParentStrength.xcodeproj -scheme ParentStrength \
    -configuration Release -destination 'generic/platform=iOS' \
    -derivedDataPath "$PWD/DerivedData/design" \
    -archivePath "${ARCHIVE_PATH:-$PWD/build/ParentStrength-${1:-unsigned}.xcarchive}" \
    CURRENT_PROJECT_VERSION="$build" "${options[@]}" archive
