#!/bin/bash
# Round 26: walks every designed screen in the real app, muted, on two simulators, and compares with the design.
# tools/v26/tour.sh [10,22]      only those screens. Build first with CONFIGURATION=Debug ./tools/build.sh
cd "$(dirname "$0")/../.." || exit 1
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
APP=DerivedData/design/Build/Products/Debug-iphonesimulator/ParentStrength.app; ID=com.coulsonz.ParentStrength; OUT=${OUT:-validation/round26/app}
mkdir -p "$OUT"
walk() {
  xcrun simctl install "$1" "$APP" || exit 1
  local data; data=$(xcrun simctl get_app_container "$1" $ID data); rm -f "$data/Documents/tour/done"
  xcrun simctl terminate "$1" $ID 2>/dev/null
  local only=(); [ -n "$2" ] && only=(-only "$2")
  local pid; pid=$(xcrun simctl launch "$1" $ID -demo tour -mute YES "${only[@]}" | awk '{print $2}')
  for _ in $(seq 200); do [ -f "$data/Documents/tour/done" ] && break; kill -0 "$pid" 2>/dev/null || break; sleep 1; done
  [ -f "$data/Documents/tour/done" ] || echo "tour did not finish on $1"
  cp "$data"/Documents/tour/*.png "$OUT/"; [ -s "$data/Documents/tour/done" ] && echo "$1 never reached the designed moment: $(cat "$data/Documents/tour/done")"
}
for d in ${DEVICES:-PS-Pro393 PS-SE}; do walk "$d" "$1" & done; wait
[[ "$OUT" == validation/round26/app ]] || exit 0
/usr/bin/python3 tools/v26/compare.py $(echo "$1" | tr ',' ' ')
