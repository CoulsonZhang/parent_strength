#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
device="${UDID:?set UDID to booted simulator}"
xcrun simctl install "$device" "${APP_PATH:-DerivedData/design/Build/Products/Debug-iphonesimulator/ParentStrength.app}"
capture(){
    if [[ -n "${ONLY:-}" && " $ONLY " != *" $1 "* ]]; then return 0; fi
    local file
    for file in validation/round26/v22/"$1"_*.png; do
        xcrun simctl launch --terminate-running-process "$device" com.coulsonz.ParentStrength -mute YES -demo "$2" -demoAt "${3:-0}" -demoCompanion min -freezeFrame YES -referenceFrame YES -reminderHour 9 >/dev/null
        sleep 1.1
        xcrun simctl io "$device" screenshot "validation/round26/sim/${file##*/}"
    done
}
if (( $# )); then capture "$@"; exit; fi
capture 10 home
capture 22 workout 302
capture 04 pick
capture 01 setup
capture 03 identity
capture 11 place
capture 12 workout 12
capture 20 workout 67
capture 21 workout 273
capture 23 workout 347
capture 24 workout 414
capture 25 workout 478
capture 26 workout 563
capture 28 workout 585
capture 30 paused 302
capture 32 unwellCheck 302
capture 40 checkin
capture 43 amount
capture 44 completed
capture 50 calendar
capture 60 settings
capture 61 address
capture 62 role
capture 65 previousStop
capture 70 family
capture 71 familyDetail
capture 72 familyEmpty
capture 73 familySetup
capture 74 familyInvite
capture 75 join
capture 76 oneConsent
capture 77 sharing
capture 02 volume
capture 13 after
capture 29 low 307
capture 31 skipped 302
capture 33 stopped
capture 41 symptoms
capture 42 where
capture 45 part
capture 46 reminder
capture 51 calendarEmpty
capture 63 again
capture 64 resume 347
capture 80 gate
capture 81 stable
capture 82 table
capture 83 support
capture 27 carry
