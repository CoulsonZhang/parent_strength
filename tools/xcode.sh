#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -z ${DEVELOPER_DIR:-} && -d /Applications/Xcode.app/Contents/Developer ]]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
project=.
case "${APP:-engineering}" in
    engineering) ;;
    design) project=design ;;
    *) echo "APP must be engineering or design" >&2; exit 2 ;;
esac
args=(-project "$project/ParentStrength.xcodeproj" -scheme ParentStrength
      -derivedDataPath "${DERIVED_DATA:-$PWD/DerivedData/${APP:-engineering}}")
case "$1" in
    build)
        exec xcodebuild "${args[@]}" -configuration "${CONFIGURATION:-Release}" \
            -destination "${DESTINATION:-generic/platform=iOS Simulator}" CODE_SIGNING_ALLOWED=NO build ;;
    test)
        exec xcodebuild "${args[@]}" -destination "${DESTINATION:-platform=iOS Simulator,name=iPhone 17,OS=latest}" \
            -parallel-testing-enabled NO test ;;
    *) exit 2 ;;
esac
