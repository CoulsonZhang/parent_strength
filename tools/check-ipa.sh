#!/bin/bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ditto -x -k "${1:?Pass the exported IPA path}" "$tmp"
app="$tmp/Payload/ParentStrength.app"
APP=design python3 "$(dirname "$0")/check_signing.py" "$app" production
# The review shortcuts may only be in an app that Apple itself limits to internal testing.
tools=$(grep -c HARDY_INTERNAL_TOOLS "$app/ParentStrength" || true)
only=$(plutil -extract TFInternalTestingOnly raw "$app/Info.plist" 2>/dev/null || echo false)
echo "Internal tools: $([[ $tools != 0 ]] && echo present || echo absent). TFInternalTestingOnly: $only"
if [[ $tools != 0 && $only != true ]]; then
    echo "This app has the internal tools but is not limited to internal testing" >&2
    exit 1
fi
for key in CFBundleIdentifier CFBundleShortVersionString CFBundleVersion; do
    plutil -extract "$key" raw "$app/Info.plist"
done
if [[ $# -gt 1 && $(plutil -extract CFBundleVersion raw "$app/Info.plist") != "$2" ]]; then
    echo "Exported IPA build differs from BUILD_NUMBER" >&2
    exit 1
fi
