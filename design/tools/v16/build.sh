# Adds a UI walkthrough target to a throwaway copy of the project and builds everything for the simulator.
set -e
source "$(dirname "$0")/env.sh"
rm -rf $W/src; mkdir -p $W/src
cd $ROOT; cp -R ParentStrength ParentStrengthTests Config ParentStrength.xcodeproj $W/src/
GEM_PATH=$(ls -d /opt/homebrew/Cellar/fastlane/*/libexec) /opt/homebrew/opt/ruby/bin/ruby $ROOT/tools/v16/make.rb
xcodebuild build-for-testing -project $W/src/ParentStrength.xcodeproj -scheme Walk -destination 'generic/platform=iOS Simulator' ARCHS=arm64 -derivedDataPath $W/dd CODE_SIGNING_ALLOWED=NO > $W/build.log 2>&1 || { grep -E "error:" $W/build.log | sort -u | head -40; exit 1; }
echo built; grep -E "warning:" $W/build.log | grep "r16/src" | sort -u | head
