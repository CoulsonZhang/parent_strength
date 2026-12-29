#!/bin/zsh
# Incremental simulator build into /tmp, outside the project. Prints errors and the result only.
cd "${0:A:h}/../.."; export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -derivedDataPath /tmp/ps11 -destination 'generic/platform=iOS Simulator' ARCHS=arm64 build-for-testing > /tmp/ps11-build.log 2>&1
grep -E 'error:|\.swift:.*warning:|TEST BUILD' /tmp/ps11-build.log | sort -u
