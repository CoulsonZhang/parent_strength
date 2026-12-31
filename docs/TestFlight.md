# 硬朗 · TestFlight

Run from the repository root on macOS with full Xcode. These commands target
the Round 20 app under design/. TestFlight is on hold until owner approval.

## Local archive

```sh
./tools/sign-check.sh
./tools/archive.sh unsigned
plutil -p build/ParentStrength-unsigned.xcarchive/Info.plist
```

Expect arm64, com.coulsonz.ParentStrength and an empty signing identity.
Rebuild signed for distribution. Local archives and exports under build/
are replaced on subsequent runs. Save the signed archive and dSYMs for each release.

## Internal tools

`INTERNAL=1 ./tools/archive.sh unsigned` adds the review shortcuts of
[InternalTools.swift](../design/ParentStrength/Views/InternalTools.swift): seven taps on
the version below the settings rows open the page with the switch. Use it only for
internal TestFlight, exported with `testFlightInternalTestingOnly` true, which
Apple does not allow in the App Store or external testing.

**Without INTERNAL=1 the file is not compiled.** Release, external and App Store builds
are made without it, including `fastlane ios package`. `tools/check-ipa.sh` prints
whether the tools are present and fails if they are in an app that is not marked
for internal testing only. Never submit an archive made with INTERNAL=1.

## Before signing

Complete the [owner checklist](../OWNER-CHECKLIST.md). In Xcode, sign in,
choose the paid team, confirm automatic signing for both configurations,
and resolve any device registration or private key access prompts. Confirm
distribution signing access, the App Store Connect app record, push and
CloudKit capabilities, and the production CloudKit schema.

Use major.minor.patch for MARKETING_VERSION (initially 1.0.0). Change both
app configurations together for breaking changes, features or fixes respectively.
CURRENT_PROJECT_VERSION defaults to 1 for local builds. For uploads reserve
the next positive integer above all previous uploads, including across version
changes. Coordinate a single counter across operators and CI. Use 1 only for
the first upload. Xcode export preserves this number.

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
export TEAM_ID='YOURTEAMID'  # replace with the owner's ten-character Team ID
export BUILD_NUMBER=1       # replace with the reserved number
mkdir -p build
cp -n fastlane/notes-template.txt build/notes.txt
${EDITOR:-vi} build/notes.txt
```

Replace all bracketed fields and check the version and build before each upload.

## Signed archive and export

Choose one packaging command sequence. Both write build/export/ParentStrength.ipa
using [ExportOptions.plist](../Config/ExportOptions.plist).

With Fastlane (gym), run `fastlane ios package`. With Xcode directly, run

```sh
./tools/archive.sh signed &&
xcodebuild -exportArchive -allowProvisioningUpdates \
  -archivePath build/ParentStrength-signed.xcarchive \
  -exportOptionsPlist Config/ExportOptions.plist \
  -exportPath build/export
```

The signed script runs this archive command with the selected team and build.

```sh
xcodebuild -project design/ParentStrength.xcodeproj -scheme ParentStrength \
  -configuration Release -destination 'generic/platform=iOS' \
  -derivedDataPath "$PWD/DerivedData/design" \
  -archivePath "$PWD/build/ParentStrength-signed.xcarchive" \
  -allowProvisioningUpdates DEVELOPMENT_TEAM="$TEAM_ID" \
  CURRENT_PROJECT_VERSION="$BUILD_NUMBER" archive
```

## Upload once

Check the printed bundle ID, version and build. The check verifies the
signature and production APNs and CloudKit entitlements on the exported app.

```sh
./tools/check-ipa.sh build/export/ParentStrength.ipa "$BUILD_NUMBER"
```

For Pilot, use an absolute path to a Fastlane App Store Connect API key JSON
file outside the checkout with key_id, issuer_id and key (private key contents).
Use an account with access to upload and edit beta metadata. Keep credentials
out of Git. Pilot uses build/notes.txt and waits for processing.

```sh
export ASC_API_KEY_JSON="$HOME/.config/fastlane/parent-strength.json"
fastlane ios upload
```

Alternatively, use the Xcode account without a Pilot key. This re-exports
the same signed archive directly to App Store Connect. Paste build/notes.txt
into What to Test after processing.

```sh
cp Config/ExportOptions.plist build/UploadOptions.plist &&
plutil -replace destination -string upload build/UploadOptions.plist &&
xcodebuild -exportArchive -allowProvisioningUpdates \
  -archivePath build/ParentStrength-signed.xcarchive \
  -exportOptionsPlist build/UploadOptions.plist \
  -exportPath build/upload
```

Confirm processing and export compliance in TestFlight. Verify the intended
internal group and test the build on a device. External distribution and
Beta App Review are separate owner actions. If processing stalls, check
App Store Connect for the build before retrying.
