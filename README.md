# 硬朗 · Parent Strength

Open the root [Xcode project](ParentStrength.xcodeproj) for engineering. It includes the workout engine, local storage, family sharing prototype and tests. See [product decisions](PROJECT.md), [engineering history](PROCESS.md) and [device setup](OWNER-CHECKLIST.md).

[Design](design/) preserves the independent SwiftUI prototype with its own project, [mockups](design/mockups/final/), [v3 artwork](design/mockups/v3/), rendering tools and [design history](design/PROCESS.md). Its source diverged from the root app. Run the projects separately with distinct DerivedData paths. Both use the same bundle ID, so installing one may replace the other.

[Briefs](docs/briefs/) cover rounds 1–10. The [audit reference](growing-stronger.txt) is the supplied unchanged text extract of *Growing Stronger* by Seguin, Epping, Buchner, Bloch and Nelson, © 2002 Tufts University. See its distribution notice and separate PAR-Q credit on lines 95–116.
