# run.sh <simulator id> <test id> <shots dir> [big]   Never plays sound: every launch passes -mute or -demo.
source "$(dirname "$0")/env.sh"
id=$1; mkdir -p "$3"
xcrun simctl boot $id 2>/dev/null; xcrun simctl bootstatus $id >/dev/null
xcrun simctl status_bar $id override --time 9:41 --batteryLevel 100 --batteryState charged
[[ "$2" = WalkUI/RealFlow* ]] && xcrun simctl uninstall $id com.coulsonz.ParentStrength
log=$W/$(basename $2)-${id:0:4}.log
TEST_RUNNER_SHOTS="$3" TEST_RUNNER_BIG=$4 xcodebuild test-without-building -xctestrun $W/dd/Build/Products/Walk_*.xctestrun -destination "id=$id" -only-testing:$2 -parallel-testing-enabled NO > $log 2>&1; echo "exit $?"
grep -E "error:|Executed|crash" $log | sort -u | head -30
