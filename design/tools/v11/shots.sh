#!/bin/zsh
# tools/v11/shots.sh <simulator name> <prefix> [screen ...]   Demo screens to screenshots/r11/
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer; cd "${0:A:h}/../.."
sim=$1 pre=$2; shift 2; out=screenshots/r11; mkdir -p $out; app=com.coulsonz.ParentStrength
xcrun simctl install $sim /tmp/ps11/Build/Products/Debug-iphonesimulator/ParentStrength.app
(( $# )) || set -- who pick home settings consent family familyDetail familySetup familyInvite familyEmpty
for s in $@; do
  xcrun simctl launch --terminate-running-process $sim $app -demo $s -demoRole mother ${=EXTRA} >/dev/null; sleep ${WAIT:-1.8}
  xcrun simctl io $sim screenshot $out/${pre}_$s.png >/dev/null 2>&1
done
