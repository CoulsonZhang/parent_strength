# 硬朗 · Parent Strength

Round 28 builds, tests and packages the [MVP](design/ParentStrength.xcodeproj). CZ will review the [simulator gallery](validation/round28/index.html) before authorizing a TestFlight upload. See the [validation report](PROCESS.md#round-28--2026-12-30).

Open the root [Xcode project](ParentStrength.xcodeproj) for engineering. It includes the workout engine, local storage, family sharing prototype and tests. See [product decisions](PROJECT.md), [engineering history](PROCESS.md) and [device setup](OWNER-CHECKLIST.md).

[Design](design/) preserves the independent SwiftUI prototype with its own project, [mockups](design/mockups/final/), [v3 artwork](design/mockups/v3/), rendering tools and [design history](design/PROCESS.md). Its source diverged from the root app. Run the projects separately with distinct DerivedData paths. Both use the same bundle ID, so installing one may replace the other.

[Briefs](docs/briefs/) cover rounds 1–10. The [audit reference](growing-stronger.txt) is the supplied unchanged text extract of *Growing Stronger* by Seguin, Epping, Buchner, Bloch and Nelson, © 2002 Tufts University. See its distribution notice and separate PAR-Q credit on lines 95–116.

## Developer setup

Use macOS with full Xcode, an installed iOS Simulator runtime and Python 3. Round 13 used Xcode 26.2 and an iPhone 17 running iOS 26.2. Open Xcode once to complete first launch and install the runtime. The build and test scripts use `/Applications/Xcode.app` when available. Set `DEVELOPER_DIR` to select another installation.

From the repository root, run each step on a macOS runner. Each command returns the underlying tool's exit status.

```sh
./tools/sign-check.sh
./tools/build.sh
./tools/test.sh
```

The build produces an unsigned Release simulator app in `DerivedData/design/Build/Products/Release-iphonesimulator/`. Tests use the scheme's test configuration and run serially on iPhone 17 with the latest installed OS. Both steps accept `DERIVED_DATA` and `DESTINATION`. To select another simulator, use its ID from `xcrun simctl list devices available` with the same Xcode selected.

```sh
DESTINATION="platform=iOS Simulator,id=$UDID" ./tools/test.sh
DESTINATION='generic/platform=iOS' ./tools/build.sh
APP=design CONFIGURATION=Debug ./tools/build.sh
```

Set `APP=engineering` to run the older root project in `DerivedData/engineering`. Use separate simulators to preserve each app's data.

The default signing check validates project settings, entitlements and CloudKit identifiers offline. To also verify the signature and entitlements of an exported device app, run `./tools/sign-check.sh /path/to/ParentStrength.app development` or use `production` for a distribution export. See the [owner checklist](OWNER-CHECKLIST.md) for provisioning.

## TestFlight

Run `./tools/archive.sh` for an unsigned device archive. Follow the [release guide](docs/TestFlight.md) for versioning, owner setup, signed export and upload.
