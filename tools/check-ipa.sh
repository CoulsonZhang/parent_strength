#!/bin/bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ditto -x -k "${1:?Pass the exported IPA path}" "$tmp"
app="$tmp/Payload/ParentStrength.app"
APP=engineering python3 "$(dirname "$0")/check_signing.py" "$app" production
for key in CFBundleIdentifier CFBundleShortVersionString CFBundleVersion; do
    plutil -extract "$key" raw "$app/Info.plist"
done
if [[ $# -gt 1 && $(plutil -extract CFBundleVersion raw "$app/Info.plist") != "$2" ]]; then
    echo "Exported IPA build differs from BUILD_NUMBER" >&2
    exit 1
fi
